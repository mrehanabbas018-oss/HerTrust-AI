/// Phone number normalisation helper for HerTrust AI.
///
/// Pakistan phone numbers can arrive in many formats:
///   0300-1234567   → raw digits: 03001234567
///   +923001234567  → already in international format
///   923001234567   → international without +
///   03001234567    → local 11-digit (most common)
///   3001234567     → local without leading 0
///
/// Rules (from Section 2 spec):
/// 1. Strip spaces, dashes, parentheses, and dots.
/// 2. Validate: digits only, 10–13 characters.
/// 3. For WhatsApp deep-links, convert the local 0xxx form to +92xxx.

library;

class PhoneHelper {
  static bool isValid(String value) => validate(value) == null;
  PhoneHelper._(); // static-only class, no instances

  // ---------------------------------------------------------------------------
  // Normalise: strip whitespace and punctuation, return clean digit-only string.
  // ---------------------------------------------------------------------------
  static String normalise(String raw) {
    // Remove anything that is not a digit or a leading '+'.
    final stripped = raw.replaceAll(RegExp(r'[\s\-().]+'), '');
    return stripped;
  }

  // ---------------------------------------------------------------------------
  // Validate: cleaned phone must be 10–13 characters and numeric (+ allowed).
  // Returns null when valid; returns an error string when invalid.
  // ---------------------------------------------------------------------------
  static String? validate(String raw) {
    final clean = normalise(raw);
    // Remove a leading '+' for length check
    final digits = clean.startsWith('+') ? clean.substring(1) : clean;
    if (digits.isEmpty) return 'Phone number is required';
    if (!RegExp(r'^\d+$').hasMatch(digits)) {
      return 'Phone number must contain digits only';
    }
    if (digits.length < 10 || digits.length > 13) {
      return 'Phone number must be 10–13 digits (e.g. 0300 1234567)';
    }
    return null; // valid
  }

  // ---------------------------------------------------------------------------
  // toWhatsApp: convert local Pakistani number to +92… for wa.me links.
  //
  // Examples:
  //   03001234567   → +923001234567
  //   923001234567  → +923001234567
  //   +923001234567 → +923001234567   (already correct)
  //   3001234567    → +923001234567   (10-digit starting with 3xx)
  // ---------------------------------------------------------------------------
  static String toWhatsApp(String raw) {
    final clean = normalise(raw);

    // Already in international format
    if (clean.startsWith('+92')) return clean;

    // Strip leading +
    final digits = clean.startsWith('+') ? clean.substring(1) : clean;

    if (digits.startsWith('92') && digits.length >= 12) {
      // e.g. 923001234567 → +923001234567
      return '+$digits';
    }

    if (digits.startsWith('0') && digits.length == 11) {
      // e.g. 03001234567 → +923001234567 (replace leading 0 with +92)
      return '+92${digits.substring(1)}';
    }

    if (digits.length == 10 && digits.startsWith('3')) {
      // e.g. 3001234567 → +923001234567
      return '+92$digits';
    }

    // Return as-is with + if we cannot recognise the pattern
    return '+$digits';
  }

  // ---------------------------------------------------------------------------
  // Display: format a normalised number nicely for on-screen display.
  // Returns the raw value unchanged if it doesn't match a known pattern.
  // ---------------------------------------------------------------------------
  static String display(String raw) {
    final clean = normalise(raw);
    final digits = clean.startsWith('+') ? clean.substring(1) : clean;

    // Local 11-digit: 03001234567 → 0300 123 4567
    if (digits.startsWith('0') && digits.length == 11) {
      return '${digits.substring(0, 4)} ${digits.substring(4, 7)} ${digits.substring(7)}';
    }

    // International +923001234567 → +92 300 123 4567
    if (digits.startsWith('92') && digits.length == 12) {
      return '+92 ${digits.substring(2, 5)} ${digits.substring(5, 8)} ${digits.substring(8)}';
    }

    return clean;
  }
}
