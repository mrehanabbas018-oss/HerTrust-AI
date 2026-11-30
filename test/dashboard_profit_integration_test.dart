import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hertrust_features/core/models/delivered_order.dart';
import 'package:hertrust_features/features/dashboard/dashboard_screen.dart';
import 'package:hertrust_features/features/expenses/expense_model.dart';
import 'package:hertrust_features/features/profit/profit_screen.dart';

void main() {
  group('Dashboard and Profit Screen expense updates', () {
    testWidgets(
      'DashboardScreen recalculates monthly total and count on expense edit and delete',
      (WidgetTester tester) async {
        final now = DateTime.now();

        // Initial list with 2 expenses in the current month
        final expense1 = Expense(
          id: 'exp-1',
          category: 'Packaging',
          amount: 500,
          note: 'Boxes',
          date: now,
        );
        final expense2 = Expense(
          id: 'exp-2',
          category: 'Transport',
          amount: 300,
          note: 'Fuel',
          date: now,
        );

        List<Expense> currentExpenses = [expense1, expense2];

        await tester.pumpWidget(
          MaterialApp(
            home: StatefulBuilder(
              builder: (context, setState) {
                return Scaffold(
                  body: DashboardScreen(
                    expenses: currentExpenses,
                    onOpenExpenses: () {},
                  ),
                  floatingActionButton: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FloatingActionButton(
                        key: const ValueKey('edit_btn'),
                        onPressed: () {
                          setState(() {
                            // Simulate editing expense1: 500 -> 900
                            currentExpenses = [
                              expense1.copyWith(amount: 900),
                              expense2,
                            ];
                          });
                        },
                      ),
                      FloatingActionButton(
                        key: const ValueKey('delete_btn'),
                        onPressed: () {
                          setState(() {
                            // Simulate deleting expense2
                            currentExpenses = [expense1.copyWith(amount: 900)];
                          });
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );

        // Initial state: 500 + 300 = 800, count = 2
        expect(find.text('Rs. 800'), findsOneWidget);
        expect(find.text('2'), findsOneWidget);

        // Trigger edit
        await tester.tap(find.byKey(const ValueKey('edit_btn')));
        await tester.pumpAndSettle();

        // Updated state: 900 + 300 = 1200, count = 2
        expect(find.text('Rs. 1,200'), findsOneWidget);
        expect(find.text('2'), findsOneWidget);

        // Trigger delete
        await tester.tap(find.byKey(const ValueKey('delete_btn')));
        await tester.pumpAndSettle();

        // Final state: 900, count = 1
        expect(find.text('Rs. 900'), findsOneWidget);
        expect(find.text('1'), findsOneWidget);
      },
    );

    testWidgets(
      'ProfitScreen updates other expenses and net profit when expenses change',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final now = DateTime.now();

        final expense1 = Expense(
          id: 'exp-1',
          category: 'Utilities',
          amount: 400,
          date: now,
        );

        List<Expense> currentExpenses = [expense1];

        await tester.pumpWidget(
          MaterialApp(
            home: StatefulBuilder(
              builder: (context, setState) {
                return Scaffold(
                  body: ProfitScreen(expenses: currentExpenses),
                  floatingActionButton: FloatingActionButton(
                    key: const ValueKey('update_expense'),
                    onPressed: () {
                      setState(() {
                        // Change expense from 400 to 1000
                        currentExpenses = [expense1.copyWith(amount: 1000)];
                      });
                    },
                  ),
                );
              },
            ),
          ),
        );

        // In initial state, other expenses card shows Rs. 400
        expect(find.text('Rs. 400'), findsOneWidget);

        // Trigger expense update
        await tester.tap(find.byKey(const ValueKey('update_expense')));
        await tester.pumpAndSettle();

        // In updated state, other expenses card shows Rs. 1,000
        expect(find.text('Rs. 1,000'), findsOneWidget);
      },
    );

    testWidgets('DashboardScreen renders category breakdown and weekly trend', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final now = DateTime.now();
      final expenses = [
        Expense(
          id: 'e1',
          category: 'Packaging',
          amount: 1500,
          date: DateTime(now.year, now.month, 3), // Week 1
        ),
        Expense(
          id: 'e2',
          category: 'Materials',
          amount: 2500,
          date: DateTime(now.year, now.month, 10), // Week 2
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(expenses: expenses, onOpenExpenses: () {}),
        ),
      );
      await tester.pumpAndSettle();

      // Business overview
      expect(find.text('Monthly Expenses'), findsOneWidget);
      expect(find.text('Rs. 4,000'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);

      // Category breakdown
      expect(find.text('Category Breakdown'), findsOneWidget);
      expect(find.text('Packaging'), findsOneWidget);
      expect(find.text('Materials'), findsWidgets);

      // Top category insight
      expect(find.text('Top Expense Category'), findsOneWidget);
      expect(find.text('Materials'), findsWidgets);

      // Weekly expense trend
      expect(find.text('Weekly Expense Trend'), findsOneWidget);
      expect(find.text('W1 (1-7)'), findsOneWidget);
      expect(find.text('W2 (8-14)'), findsOneWidget);
    });

    testWidgets(
      'ProfitScreen accurately calculates gross and net profit with DeliveredOrders',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final now = DateTime.now();
        final expenses = [
          Expense(id: 'e1', category: 'Utilities', amount: 500, date: now),
        ];

        final orders = [
          DeliveredOrder(
            id: 'ord-1',
            date: now,
            totalAmount: 3000,
            productCost: 1000,
            deliveryCost: 200,
            otherCost: 100,
            customerName: 'Amina Tariq',
          ),
        ];

        await tester.pumpWidget(
          MaterialApp(
            home: ProfitScreen(expenses: expenses, orders: orders),
          ),
        );
        await tester.pumpAndSettle();

        // Total sales: 3000 (appears in Summary Card and Order Row)
        expect(find.text('Rs. 3,000'), findsWidgets);

        // Order costs: 1000 + 200 + 100 = 1300
        expect(find.text('Rs. 1,300'), findsOneWidget);

        // Gross profit: 3000 - 1300 = 1700
        expect(find.text('Rs. 1,700'), findsOneWidget);

        // Other expenses: 500
        expect(find.text('Rs. 500'), findsOneWidget);

        // Net profit: 1700 - 500 = 1200
        expect(find.text('Rs. 1,200'), findsOneWidget);

        // Delivered order detail is displayed
        expect(find.text('Amina Tariq'), findsOneWidget);
      },
    );
  });
}
