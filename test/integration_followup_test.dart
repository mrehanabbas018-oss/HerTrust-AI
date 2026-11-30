import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hertrust_features/app/integration_router.dart';
import 'package:hertrust_features/core/services/receipt_service.dart';
import 'package:hertrust_features/features/dashboard/dashboard_screen.dart';
import 'package:hertrust_features/features/orders/order_item_model.dart';
import 'package:hertrust_features/features/orders/order_model.dart';

void main() {
  test('customer invoice excludes seller-only costs and uses cumulative paid total', () {
    final order = OrderModel(
      id: 'invoice-fixture',
      sellerId: 'seller',
      customerId: 'customer',
      total: 3250,
      deliveryCost: 250,
      otherCost: 100,
      advanceAmount: 2000,
      paymentStatus: PaymentStatus.partial,
      createdAt: DateTime(2026, 11, 9),
      items: const [
        OrderItemModel(
          productName: 'Test product',
          quantity: 2,
          unitPrice: 1500,
          unitCost: 800,
        ),
      ],
    );
    final receipt = ReceiptService.generateTextReceipt(
      order: order,
      businessName: 'Test business',
    );
    expect(receipt, contains('GRAND TOTAL:'));
    expect(receipt, contains('Rs. 3,250'));
    expect(receipt, contains('Total Received:'));
    expect(receipt, contains('Rs. 2,000'));
    expect(receipt, contains('Rs. 1,250'));
    expect(receipt, isNot(contains('Packaging & Other:')));
    expect(receipt, isNot(contains('Rs. 100')));
    expect(receipt, isNot(contains('Rs. 800')));
  });

  testWidgets(
    'Dashboard exposes a refresh action without replacing expense data',
    (tester) async {
      var refreshes = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(
            expenses: const [],
            onOpenExpenses: () {},
            onRefreshBusiness: () => refreshes++,
          ),
        ),
      );
      await tester.tap(find.byTooltip('Refresh business data'));
      expect(refreshes, 1);
      expect(find.text('Monthly Expenses'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Money navigation reuses the root page and its existing state', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (_, state) =>
              _HomeProbe(tab: state.uri.queryParameters['tab'] ?? '0'),
        ),
        GoRoute(path: '/business', builder: (_, _) => const BusinessHub()),
        GoRoute(
          path: '/money',
          builder: (_, _) => const _HomeProbe(tab: '1'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Increment cache'));
    await tester.pump();
    router.push('/business');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Money: Expenses & Profit'));
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.toString(), '/home?tab=1');
    expect(find.text('cache:1/tab:1'), findsOneWidget);
    expect(find.byType(_HomeProbe, skipOffstage: false), findsOneWidget);
  });
}

class _HomeProbe extends StatefulWidget {
  final String tab;
  const _HomeProbe({required this.tab});
  @override
  State<_HomeProbe> createState() => _HomeProbeState();
}

class _HomeProbeState extends State<_HomeProbe> {
  var count = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        Text('cache:$count/tab:${widget.tab}'),
        TextButton(
          onPressed: () => setState(() => count++),
          child: const Text('Increment cache'),
        ),
      ],
    ),
  );
}
