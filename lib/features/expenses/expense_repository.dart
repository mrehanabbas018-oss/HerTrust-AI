
import 'expense_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ExpenseRepository {
  SupabaseClient get supabase => Supabase.instance.client;
  List<Expense> expenses = [];

  // Add a new expense
  void addExpense(Expense expense) {
    expenses.add(expense);
  }

  // Get all expenses
  List<Expense> getExpenses() {
    return List.from(expenses);
  }

Future<void> saveExpense(Expense expense) async {
  final user = supabase.auth.currentUser;

  if (user == null) {
    throw Exception('Please log in first');
  }

  await supabase.from('expenses').insert({
    'seller_id': user.id,
    'category': expense.category,
    'amount': expense.amount,
    'note': expense.note,
    'spent_on': expense.date.toIso8601String().split('T').first,
  });
}

  
Future<List<Expense>> loadExpenses() async {
  final user = supabase.auth.currentUser;

  if (user == null) {
    throw Exception('Please log in first');
  }

  final data = await supabase
      .from('expenses')
      .select('category, amount, note, spent_on')
      .eq('seller_id', user.id)
      .order('spent_on', ascending: false);

  expenses = data.map((row) {
    return Expense(
      category: row['category'] as String,
      amount: row['amount'] as int,
      note: row['note'] as String? ?? '',
      date: DateTime.parse(row['spent_on'] as String),
    );
  }).toList();

  return getExpenses();
}

}