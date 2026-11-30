/// Categorical risk level determined by the Risk Engine (Section 5).
enum RiskLevel {
  low,
  medium,
  high;

  String get label {
    switch (this) {
      case RiskLevel.low:
        return 'Low Risk';
      case RiskLevel.medium:
        return 'Medium Risk';
      case RiskLevel.high:
        return 'High Risk';
    }
  }

  String get key => name;
}

/// Structured outcome of a risk evaluation.
class RiskAssessmentResult {
  /// Numerical risk score from 0 (safest) to 100 (highest risk).
  final int score;

  /// Risk level category: 'low' (0-29), 'medium' (30-59), 'high' (60+).
  final RiskLevel riskLevel;

  /// Plain sentence explanations detailing each triggered rule.
  final List<String> reasons;

  /// Recommended advance payment amount in whole PKR based on the risk level.
  final int recommendedAdvance;

  const RiskAssessmentResult({
    required this.score,
    required this.riskLevel,
    required this.reasons,
    required this.recommendedAdvance,
  });

  String get level => riskLevel.key;
  bool get isLow => riskLevel == RiskLevel.low;
  bool get isMedium => riskLevel == RiskLevel.medium;
  bool get isHigh => riskLevel == RiskLevel.high;

  factory RiskAssessmentResult.fromJson(Map<String, dynamic> json) {
    final score = (json['score'] as num?)?.toInt() ?? 0;
    final levelStr = (json['level'] as String?)?.toLowerCase() ?? 'low';
    final level = levelStr == 'high'
        ? RiskLevel.high
        : (levelStr == 'medium' ? RiskLevel.medium : RiskLevel.low);
    final reasons =
        (json['reasons'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        [];
    final recommended = (json['recommended_advance'] as num?)?.toInt() ?? 0;

    return RiskAssessmentResult(
      score: score,
      riskLevel: level,
      reasons: reasons,
      recommendedAdvance: recommended,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'score': score,
      'level': level,
      'reasons': reasons,
      'recommended_advance': recommendedAdvance,
    };
  }

  @override
  String toString() =>
      'RiskAssessmentResult(score: $score, level: $level, reasons: ${reasons.length})';
}

/// Pure Dart Risk Service implementing Section 5 of HerTrust AI.
///
/// Rules:
///   1. New customer: +30
///   2. Blocked: +50
///   3. Trust below 40: +30
///   4. 2 or more cancelled orders: +20
///   5. Total over 2x seller average (or over Rs. 5000 when fewer than 5 orders): +25
///   6. No advance: +20
///   7. Address missing or under 15 chars: +15
///
/// Boundaries & Levels:
///   - Cap: 100 max, 0 min
///   - Low: 0 - 29
///   - Medium: 30 - 59
///   - High: 60+
class RiskService {
  /// Pure Dart deterministic evaluation function.
  static RiskAssessmentResult evaluate({
    required bool isNewCustomer,
    required bool isBlocked,
    required int? customerTrustScore,
    required int cancelledOrdersCount,
    required int orderTotal,
    required int advanceAmount,
    required String? deliveryAddress,
    int sellerTotalOrders = 0,
    int sellerAverageOrderValue = 0,
  }) {
    final List<String> reasons = [];
    int rawScore = 0;

    // Rule 1: New customer (+30)
    if (isNewCustomer) {
      rawScore += 30;
      reasons.add('New customer without prior purchase history (+30).');
    }

    // Rule 2: Blocked customer (+50)
    if (isBlocked) {
      rawScore += 50;
      reasons.add(
        'Customer is marked as blocked or untrusted in records (+50).',
      );
    }

    // Rule 3: Trust below 40 (+30)
    if (customerTrustScore != null && customerTrustScore < 40) {
      rawScore += 30;
      reasons.add(
        'Customer trust score is below 40 ($customerTrustScore/100) (+30).',
      );
    }

    // Rule 4: 2 or more cancelled orders (+20)
    if (cancelledOrdersCount >= 2) {
      rawScore += 20;
      reasons.add(
        'Customer has $cancelledOrdersCount previously cancelled orders (+20).',
      );
    }

    // Rule 5: Total over 2x seller average (or over Rs. 5000 when fewer than 5 orders) (+25)
    if (sellerTotalOrders < 5) {
      if (orderTotal > 5000) {
        rawScore += 25;
        reasons.add(
          'Order total of Rs. $orderTotal exceeds Rs. 5,000 for a seller with fewer than 5 orders (+25).',
        );
      }
    } else {
      if (sellerAverageOrderValue > 0 &&
          orderTotal > (2 * sellerAverageOrderValue)) {
        rawScore += 25;
        reasons.add(
          'Order total of Rs. $orderTotal exceeds twice your average order value of Rs. $sellerAverageOrderValue (+25).',
        );
      }
    }

    // Rule 6: No advance (+20)
    if (advanceAmount <= 0) {
      rawScore += 20;
      reasons.add('No advance payment recorded for this order (+20).');
    }

    // Rule 7: Address missing or under 15 characters (+15)
    final trimmedAddress = deliveryAddress?.trim() ?? '';
    if (trimmedAddress.length < 15) {
      rawScore += 15;
      reasons.add('Delivery address is missing or under 15 characters (+15).');
    }

    // Cap score at 100, minimum 0
    final finalScore = rawScore.clamp(0, 100);

    // Determine level: Low (0-29), Medium (30-59), High (60+)
    final RiskLevel level;
    if (finalScore >= 60) {
      level = RiskLevel.high;
    } else if (finalScore >= 30) {
      level = RiskLevel.medium;
    } else {
      level = RiskLevel.low;
    }

    // Recommended advance calculation:
    // - High: 50% of total
    // - Medium: 30% of total
    // - Low: 0 (COD safe)
    int recommendedAdvance = 0;
    if (level == RiskLevel.high) {
      recommendedAdvance = (orderTotal * 0.5).round();
    } else if (level == RiskLevel.medium) {
      recommendedAdvance = (orderTotal * 0.3).round();
    }

    if (reasons.isEmpty) {
      reasons.add(
        'Verified buyer with healthy safety profile and positive track record.',
      );
    }

    return RiskAssessmentResult(
      score: finalScore,
      riskLevel: level,
      reasons: reasons,
      recommendedAdvance: recommendedAdvance,
    );
  }

  // ---------------------------------------------------------------------------
  // Trust Score Updates
  // ---------------------------------------------------------------------------

  /// Calculates the updated customer trust score after order completion.
  /// - Delivered: +10
  /// - Cancelled or No-Show: -15
  /// - Clamped between 0 and 100
  static int calculateUpdatedTrustScore({
    required int currentScore,
    required bool isDelivered,
    bool isCancelled = false,
  }) {
    int delta = 0;
    if (isDelivered) {
      delta = 10;
    } else if (isCancelled) {
      delta = -15;
    }
    return (currentScore + delta).clamp(0, 100);
  }

  // ---------------------------------------------------------------------------
  // Bilingual Advance Request Message Generator (English & Urdu Roman)
  // ---------------------------------------------------------------------------

  /// Formats a polite, culturally resonant advance request message
  /// specifically designed for home-based Pakistani women entrepreneurs.
  static String generateAdvanceMessage({
    required String customerName,
    required String sellerName,
    required int orderTotal,
    required int recommendedAdvance,
    String? orderId,
    String? accountDetails,
  }) {
    final balance = (orderTotal - recommendedAdvance).clamp(0, orderTotal);
    final shortId = (orderId != null && orderId.length > 8)
        ? orderId.substring(0, 8).toUpperCase()
        : (orderId?.toUpperCase() ?? '');

    final buffer = StringBuffer();
    buffer.writeln('السلام علیکم $customerName! 🌸');
    buffer.writeln('Umeed hai aap kheriyat se hongi.');
    buffer.writeln('');
    buffer.writeln(
      'Thank you so much for placing an order with *$sellerName*.',
    );
    if (shortId.isNotEmpty) {
      buffer.writeln('📦 *Order Reference:* #$shortId');
    }
    buffer.writeln('💰 *Total Amount:* Rs. ${_formatRupees(orderTotal)}');
    buffer.writeln('');
    buffer.writeln(
      'Parcel confirmation aur dispatch schedule karne ke liye, baraye meherbani *Rs. ${_formatRupees(recommendedAdvance)}* advance payment transfer farma dein.',
    );
    buffer.writeln('');
    buffer.writeln(
      'Baqaya raqam (*Rs. ${_formatRupees(balance)}*) delivery ke waqt Cash on Delivery (COD) ada karni hogi.',
    );

    if (accountDetails != null && accountDetails.trim().isNotEmpty) {
      buffer.writeln('');
      buffer.writeln('💳 *Payment Accounts:*');
      buffer.writeln(accountDetails.trim());
    } else {
      buffer.writeln('');
      buffer.writeln(
        '💳 *Payment Modes:* JazzCash / EasyPaisa / Bank Transfer available hain.',
      );
    }

    buffer.writeln('');
    buffer.writeln(
      'Payment send karne ke baad screenshot yahan share kar dein taake hum foran aapka parcel pack kar lein.',
    );
    buffer.writeln('JazakAllah khair! ✨');

    return buffer.toString();
  }

  static String _formatRupees(int amount) {
    final s = amount.toString();
    final buffer = StringBuffer();
    int count = 0;
    for (int i = s.length - 1; i >= 0; i--) {
      buffer.write(s[i]);
      count++;
      if (count % 3 == 0 && i != 0) {
        buffer.write(',');
      }
    }
    return buffer.toString().split('').reversed.join('');
  }
}
