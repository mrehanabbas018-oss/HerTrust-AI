import 'package:flutter/material.dart';

/// App-wide constants and refined color system for HerTrust AI.
/// Crafted specifically for women entrepreneurs in Pakistan (food, tailoring, cosmetics, crafts):
/// - Royal Purple (#5B2A86): Trust, dignity, brand empowerment.
/// - Radiant Teal (#0F9D8A): Safety, financial growth, stability.
/// - High contrast WCAG-compliant text on soft, glare-free warm surfaces.
class AppConstants {
  // App Information
  static const String appName = 'HerTrust AI';
  static const String appTagline =
      'Empowering women home businesses with safety & trust';

  // Primary Brand Colors
  static const Color primaryPurple = Color(0xFF5B2A86);
  static const Color primaryPurpleLight = Color(0xFF783BAF);
  static const Color primaryPurpleDark = Color(0xFF431E63);
  static const Color primaryPurpleTint = Color(0xFFF3ECFA);

  // Secondary Accent Colors
  static const Color accentTeal = Color(0xFF0F9D8A);
  static const Color accentTealLight = Color(0xFF27BAA5);
  static const Color accentTealDark = Color(0xFF0B7466);
  static const Color accentTealTint = Color(0xFFE6F7F5);

  // Surface & Neutral Colors (Soft, glare-free, high contrast)
  static const Color surfaceLight = Color(0xFFF9F8FC);
  static const Color cardLight = Colors.white;
  static const Color textDark = Color(0xFF1A1423); // Charcoal Plum (WCAG AAA)
  static const Color textMuted = Color(0xFF665E73); // Slate Plum
  static const Color textSecondary = Color(0xFF888194); // Light Slate
  static const Color dividerColor = Color(0xFFECE7F3); // Soft Lilac Divider
  static const Color borderSubtle = Color(0xFFE2DCEB);

  // Order Status Colors (Roadmap A6)
  static const Color statusNew = Color(0xFF1565C0); // Rich Blue
  static const Color statusNewBg = Color(0xFFE8F1FC);
  static const Color statusConfirmed = Color(0xFF6A1B9A); // Deep Violet
  static const Color statusConfirmedBg = Color(0xFFF4E9FA);
  static const Color statusPacked = Color(0xFFE65100); // Warm Orange
  static const Color statusPackedBg = Color(0xFFFFF1E6);
  static const Color statusDelivered = Color(0xFF2E7D32); // Forest Green
  static const Color statusDeliveredBg = Color(0xFFEBF6ED);
  static const Color statusCancelled = Color(0xFF616161); // Slate Grey
  static const Color statusCancelledBg = Color(0xFFF2F2F2);

  // Payment Status Colors (Roadmap A6)
  static const Color paymentUnpaid = Color(0xFFC62828); // Crimson Red
  static const Color paymentUnpaidBg = Color(0xFFFFECEC);
  static const Color paymentPartial = Color(0xFFE65100); // Amber Orange
  static const Color paymentPartialBg = Color(0xFFFFF3E6);
  static const Color paymentPaid = Color(0xFF2E7D32); // Emerald Green
  static const Color paymentPaidBg = Color(0xFFEBF6ED);

  // Risk Level Colors (Roadmap A6)
  static const Color riskLow = Color(0xFF2E7D32); // Green
  static const Color riskLowBg = Color(0xFFEBF6ED);
  static const Color riskMedium = Color(0xFFE65100); // Amber
  static const Color riskMediumBg = Color(0xFFFFF3E6);
  static const Color riskHigh = Color(0xFFC62828); // Red
  static const Color riskHighBg = Color(0xFFFFECEC);

  // Accessibility Guidelines (Roadmap A6)
  static const double minTouchTargetSize = 48.0;
  static const double minFontSize = 14.0;
  static const double cardBorderRadius = 16.0;
  static const double buttonBorderRadius = 14.0;

  // Spacing Scale
  static const double spacingXs = 4.0;
  static const double spacingSm = 8.0;
  static const double spacingMd = 16.0;
  static const double spacingLg = 24.0;
  static const double spacingXl = 32.0;

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primaryPurple, primaryPurpleLight],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient tealGradient = LinearGradient(
    colors: [accentTeal, accentTealLight],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient headerGradient = LinearGradient(
    colors: [primaryPurple, Color(0xFF6C349C), accentTeal],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
