import 'package:flutter_test/flutter_test.dart';
import 'package:hertrust_features/features/expenses/expense_model.dart';
import 'package:hertrust_features/features/expenses/expense_repository.dart';

void main() {
  group('ExpenseRepository Local Cache', () {
    test('Add and retrieve expense', () {
      final repository = ExpenseRepository();

      final expense = Expense(
        category: 'Packaging',
        amount: 500,
        note: 'Purchased boxes',
        date: DateTime(2026, 10, 22),
      );

      repository.addExpense(expense);

      final savedExpenses = repository.getExpenses();

      expect(savedExpenses.length, 1);
      expect(savedExpenses[0].category, 'Packaging');
      expect(savedExpenses[0].amount, 500);
      expect(savedExpenses[0].note, 'Purchased boxes');
    });

    test('replaceExpense updates matching expense by id', () {
      final repository = ExpenseRepository();

      final expense1 = Expense(
        id: 'uuid-1',
        category: 'Materials',
        amount: 400,
        date: DateTime(2026, 11, 1),
      );
      final expense2 = Expense(
        id: 'uuid-2',
        category: 'Transport',
        amount: 250,
        date: DateTime(2026, 11, 2),
      );

      repository.addExpense(expense1);
      repository.addExpense(expense2);

      final updatedExpense1 = Expense(
        id: 'uuid-1',
        category: 'Materials',
        amount: 650,
        note: 'Upgraded fabric quality',
        date: DateTime(2026, 11, 1),
      );

      repository.replaceExpense(updatedExpense1);

      final all = repository.getExpenses();
      expect(all.length, 2);
      expect(all[0].amount, 650);
      expect(all[0].note, 'Upgraded fabric quality');
      expect(all[1].amount, 250);
    });

    test('removeExpense deletes matching expense by id', () {
      final repository = ExpenseRepository();

      final expense1 = Expense(
        id: 'uuid-1',
        category: 'Materials',
        amount: 400,
        date: DateTime(2026, 11, 1),
      );
      final expense2 = Expense(
        id: 'uuid-2',
        category: 'Transport',
        amount: 250,
        date: DateTime(2026, 11, 2),
      );

      repository.addExpense(expense1);
      repository.addExpense(expense2);

      repository.removeExpense('uuid-1');

      final all = repository.getExpenses();
      expect(all.length, 1);
      expect(all[0].id, 'uuid-2');
    });

    test('getExpenses returns an independent copy', () {
      final repository = ExpenseRepository();

      repository.addExpense(
        Expense(category: 'Other', amount: 100, date: DateTime(2026, 11, 6)),
      );

      final copy = repository.getExpenses();
      copy.clear();

      expect(repository.getExpenses().length, 1);
    });
  });
}
