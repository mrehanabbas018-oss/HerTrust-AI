
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hertrust_features/features/expenses/expense_list.dart';

void main() {
  testWidgets('Expense screen opens correctly',
      (WidgetTester tester) async {

    await tester.pumpWidget(
      MaterialApp(
        home: ExpenseListScreen(
          expenses: const [],
          onExpenseAdded: (_) {},
        ),
      ),
    );

    // Check Expenses heading
    expect(find.text('Expenses'), findsOneWidget);

    // Check empty expense message
    expect(
      find.text('No expenses for this selection'),
      findsOneWidget,
    );

    // Check Add Expense button
    expect(find.byIcon(Icons.add), findsOneWidget);
  });
}
