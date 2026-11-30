import 'package:intl/intl.dart';

/// Money helper utilities for HerTrust AI.
/// As per project rules:
/// - Money is stored as integers in whole Pakistani Rupees (PKR).
/// - Always displayed with the prefix 'Rs.' and comma separation: e.g. 'Rs. 1,250'.
class MoneyUtils {
  static final NumberFormat _formatter = NumberFormat('#,##0', 'en_US');

  /// Formats an integer rupee amount as 'Rs. 1,250'.
  static String formatRs(int amount) {
    return 'Rs. ${_formatter.format(amount)}';
  }

  /// Sanitizes text input and parses it to a whole integer rupee.
  /// Handles commas, decimals, currency symbols, and extra spaces.
  /// Example: "Rs. 1,250.00" -> 1250, " 500 " -> 500.
  static int parseRs(String input) {
    return tryParseRs(input) ?? 0;
  }

  /// Reject fractions and negative amounts rather than silently rounding or
  /// stripping a minus sign. Empty optional cost fields represent zero.
  static int? tryParseRs(String input) {
    final value = input.trim().replaceFirst(
      RegExp(r'^Rs\.?\s*', caseSensitive: false),
      '',
    );
    if (value.isEmpty) return 0;
    if (!RegExp(r'^(?:\d+|\d{1,3}(?:,\d{3})+)(?:\.0+)?$').hasMatch(value)) {
      return null;
    }
    return int.tryParse(value.replaceAll(',', '').split('.').first);
  }
}

/// Standalone top-level helper function for convenience
String formatRs(int amount) => MoneyUtils.formatRs(amount);
