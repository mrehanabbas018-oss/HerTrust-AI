/// Quotes CSV fields and prevents user text from becoming spreadsheet formulas.
String csvCell(String value) {
  if (RegExp(r'^[\s]*[=+@-]').hasMatch(value)) value = "'$value";
  return '"${value.replaceAll('"', '""')}"';
}

String buildCsv(List<Map<String, dynamic>> rows) {
  final buffer = StringBuffer('Category,Amount (Rs.),Note,Date\r\n');
  for (final row in rows) {
    final amount = row['amount'];
    if (amount is! num || !amount.isFinite) {
      throw const FormatException('Expense amount must be a finite number');
    }
    buffer.write(
      [
        csvCell(row['category'] as String? ?? ''),
        '"$amount"',
        csvCell(row['note'] as String? ?? ''),
        csvCell(row['spent_on'] as String? ?? ''),
      ].join(','),
    );
    buffer.write('\r\n');
  }
  return buffer.toString();
}
