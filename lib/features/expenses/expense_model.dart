
class Expense {
  String category;
  int amount;
  String note;
  DateTime date;

  Expense({
    required this.category,
    required this.amount,
    this.note = '',
    required this.date,
  });
}
