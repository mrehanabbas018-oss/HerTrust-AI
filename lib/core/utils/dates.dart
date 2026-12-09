import 'package:intl/intl.dart';

/// Date formatting helper for HerTrust AI.
/// Conforms to Roadmap A6: "Dates: show 'dd MMM yyyy'".
class DateUtilsHelper {
  static final DateFormat _displayFormat = DateFormat('dd MMM yyyy');
  static final DateFormat _displayWithTimeFormat = DateFormat(
    'dd MMM yyyy, hh:mm a',
  );

  /// Formats a DateTime as 'dd MMM yyyy' (e.g. '18 Oct 2026').
  static String formatDate(DateTime? date) {
    if (date == null) return '';
    return _displayFormat.format(date.toLocal());
  }

  /// Formats a DateTime with time (e.g. '18 Oct 2026, 03:45 PM').
  static String formatDateTime(DateTime? date) {
    if (date == null) return '';
    return _displayWithTimeFormat.format(date.toLocal());
  }

  /// Parses an ISO 8601 string or returns null safely.
  static DateTime? tryParse(String? dateStr) {
    if (dateStr == null || dateStr.trim().isEmpty) return null;
    return DateTime.tryParse(dateStr);
  }
}

/// Standalone top-level helper for formatting dates
String formatDate(DateTime? date) => DateUtilsHelper.formatDate(date);
String formatDateTime(DateTime? date) => DateUtilsHelper.formatDateTime(date);
