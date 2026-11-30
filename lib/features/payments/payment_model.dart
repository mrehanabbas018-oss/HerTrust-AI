/// Payment data model for HerTrust AI.
///
/// Maps exactly to the `payments` table:
///   id uuid, seller_id uuid, order_id uuid, amount int (PKR),
///   method text, reference text nullable, proof_path text nullable,
///   created_at timestamptz
///
/// All monetary amounts are integer PKR — no doubles for money.
class PaymentModel {
  final String id;
  final String sellerId;
  final String orderId;

  /// Amount paid in whole PKR.
  final int amount;

  /// Payment method — one of [PaymentMethod] enum values serialised as string.
  final PaymentMethod method;

  /// Optional transaction reference or note (e.g. JazzCash TXN ID).
  final String? reference;

  /// Supabase Storage path for proof-of-payment screenshot/image.
  final String? proofPath;

  final DateTime createdAt;

  const PaymentModel({
    required this.id,
    required this.sellerId,
    required this.orderId,
    required this.amount,
    required this.method,
    this.reference,
    this.proofPath,
    required this.createdAt,
  });

  // ---------------------------------------------------------------------------
  // JSON serialisation — matches Supabase column names exactly.
  // ---------------------------------------------------------------------------

  factory PaymentModel.fromJson(Map<String, dynamic> json) {
    return PaymentModel(
      id: json['id'] as String,
      sellerId: json['seller_id'] as String,
      orderId: json['order_id'] as String,
      amount: (json['amount'] as num?)?.toInt() ?? 0,
      method: PaymentMethod.fromString(json['method'] as String? ?? 'cash'),
      reference: json['reference'] as String?,
      proofPath: json['proof_path'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'seller_id': sellerId,
      'order_id': orderId,
      'amount': amount,
      'method': method.value,
      if (reference != null) 'reference': reference,
      if (proofPath != null) 'proof_path': proofPath,
      'created_at': createdAt.toIso8601String(),
    };
  }

  /// Payload for INSERT — id and seller_id filled by DB / RLS.
  Map<String, dynamic> toInsertJson() {
    return {
      'order_id': orderId,
      'amount': amount,
      'method': method.value,
      if (reference != null && reference!.isNotEmpty) 'reference': reference,
    };
  }

  PaymentModel copyWith({
    String? id,
    String? sellerId,
    String? orderId,
    int? amount,
    PaymentMethod? method,
    String? reference,
    String? proofPath,
    DateTime? createdAt,
  }) {
    return PaymentModel(
      id: id ?? this.id,
      sellerId: sellerId ?? this.sellerId,
      orderId: orderId ?? this.orderId,
      amount: amount ?? this.amount,
      method: method ?? this.method,
      reference: reference ?? this.reference,
      proofPath: proofPath ?? this.proofPath,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() =>
      'PaymentModel(id: $id, orderId: $orderId, amount: $amount, method: ${method.value})';
}

// ---------------------------------------------------------------------------
// PaymentMethod enum
// ---------------------------------------------------------------------------

/// Supported payment methods in HerTrust AI.
enum PaymentMethod {
  /// Physical cash payment.
  cash('cash', 'Cash'),

  /// JazzCash mobile wallet.
  jazzcash('jazzcash', 'JazzCash'),

  /// EasyPaisa mobile wallet.
  easypaisa('easypaisa', 'EasyPaisa'),

  /// Direct bank transfer.
  bank('bank', 'Bank Transfer'),

  /// Any other payment method not listed above.
  other('other', 'Other');

  /// Database / serialisation value.
  final String value;

  /// Human-readable label for UI display.
  final String label;

  const PaymentMethod(this.value, this.label);

  /// Parses a database string to the matching [PaymentMethod].
  /// Defaults to [PaymentMethod.cash] for unrecognised strings.
  static PaymentMethod fromString(String val) {
    switch (val.toLowerCase().trim()) {
      case 'jazzcash':
        return PaymentMethod.jazzcash;
      case 'easypaisa':
        return PaymentMethod.easypaisa;
      case 'bank':
        return PaymentMethod.bank;
      case 'other':
        return PaymentMethod.other;
      case 'cash':
      default:
        return PaymentMethod.cash;
    }
  }
}
