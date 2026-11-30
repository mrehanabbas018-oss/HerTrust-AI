class Expense {
  final String? id;
  final String category;
  final int amount;
  final String note;
  final DateTime date;

  Expense({
    this.id,
    required this.category,
    required this.amount,
    this.note = '',
    required this.date,
  });

  /// Create an Expense from a Supabase row.
  factory Expense.fromJson(Map<String, dynamic> json) {
    return Expense(
      id: json['id'] as String?,
      category: json['category'] as String,
      amount: json['amount'] as int,
      note: json['note'] as String? ?? '',
      date: DateTime.parse(json['spent_on'] as String),
    );
  }

  /// Serialize to a map suitable for Supabase insert/update.
  /// Does not include `id` or `seller_id` — those are handled by the repository.
  Map<String, dynamic> toJson() {
    return {
      'category': category,
      'amount': amount,
      'note': note,
      'spent_on': date.toIso8601String().split('T').first,
    };
  }

  /// Create a copy of this Expense with specific fields replaced.
  Expense copyWith({
    String? id,
    String? category,
    int? amount,
    String? note,
    DateTime? date,
  }) {
    return Expense(
      id: id ?? this.id,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      note: note ?? this.note,
      date: date ?? this.date,
    );
  }
}
