
import 'package:flutter_test/flutter_test.dart';
import 'package:hertrust_features/features/expenses/expense_model.dart';
import 'package:hertrust_features/features/expenses/expense_repository.dart';

void main() {
  test('Add and retrieve expense', () {
    ExpenseRepository repository = ExpenseRepository();

    Expense expense = Expense(
      category: 'Packaging',
      amount: 500,
      note: 'Purchased boxes',
      date: DateTime(2026, 10, 22),
    );

    repository.addExpense(expense);

    List<Expense> savedExpenses = repository.getExpenses();

    expect(savedExpenses.length, 1);
    expect(savedExpenses[0].category, 'Packaging');
    expect(savedExpenses[0].amount, 500);
  });
}
