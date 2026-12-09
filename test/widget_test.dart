import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hertrust_features/features/expenses/expense_list.dart';
import 'package:hertrust_features/features/expenses/expense_model.dart';

void main() {
  testWidgets('Expense screen opens with empty state', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ExpenseListScreen(
          expenses: const [],
          onExpenseAdded: (_) {},
          onExpenseUpdated: (_) async {},
          onExpenseDeleted: (_) async {},
        ),
      ),
    );

    // Check Expenses heading
    expect(find.text('Expenses'), findsOneWidget);

    // Check empty expense message
    expect(find.text('No expenses for this selection'), findsOneWidget);

    // Check Add Expense button
    expect(find.byIcon(Icons.add), findsOneWidget);
  });

  testWidgets(
    'Expense screen displays expenses and handles delete confirmation',
    (WidgetTester tester) async {
      final testExpense = Expense(
        id: 'test-uuid-1',
        category: 'Packaging',
        amount: 750,
        note: 'Ribbons and labels',
        date: DateTime.now(),
      );

      Expense? deletedExpense;

      await tester.pumpWidget(
        MaterialApp(
          home: ExpenseListScreen(
            expenses: [testExpense],
            onExpenseAdded: (_) {},
            onExpenseUpdated: (_) async {},
            onExpenseDeleted: (exp) async {
              deletedExpense = exp;
            },
          ),
        ),
      );

      // Check expense content renders in the list tile
      expect(find.widgetWithText(ListTile, 'Packaging'), findsOneWidget);
      expect(find.widgetWithText(ListTile, 'Rs. 750'), findsOneWidget);
      expect(find.text('Ribbons and labels'), findsOneWidget);

      // Open popup menu on the item
      final moreButton = find.byIcon(Icons.more_vert);
      expect(moreButton, findsOneWidget);
      await tester.tap(moreButton);
      await tester.pumpAndSettle();

      // Check Edit and Delete actions appear in menu
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);

      // Tap Delete
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      // Verify confirmation dialog appeared
      expect(find.text('Delete Expense'), findsOneWidget);
      expect(
        find.text(
          'Are you sure you want to delete this Packaging expense of Rs. 750?',
        ),
        findsOneWidget,
      );
      expect(find.text('Cancel'), findsOneWidget);

      // Confirm deletion
      final deleteConfirmButton = find.widgetWithText(FilledButton, 'Delete');
      expect(deleteConfirmButton, findsOneWidget);
      await tester.tap(deleteConfirmButton);
      await tester.pumpAndSettle();

      // Verify callback was invoked with the exact expense
      expect(deletedExpense, isNotNull);
      expect(deletedExpense!.id, 'test-uuid-1');
      expect(deletedExpense!.amount, 750);
    },
  );

  testWidgets(
    'Expense screen triggers onRefresh callback when refresh icon tapped',
    (WidgetTester tester) async {
      bool refreshCalled = false;

      await tester.pumpWidget(
        MaterialApp(
          home: ExpenseListScreen(
            expenses: const [],
            onExpenseAdded: (_) {},
            onExpenseUpdated: (_) async {},
            onExpenseDeleted: (_) async {},
            onRefresh: () async {
              refreshCalled = true;
            },
          ),
        ),
      );

      // Refresh icon button should be visible in AppBar
      final refreshBtn = find.byTooltip('Refresh expenses from cloud');
      expect(refreshBtn, findsOneWidget);

      await tester.tap(refreshBtn);
      await tester.pumpAndSettle();

      expect(refreshCalled, isTrue);
    },
  );
}
