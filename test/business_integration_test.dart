import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:hertrust_features/core/models/business_summary.dart';
import 'package:hertrust_features/core/utils/profit.dart';
import 'package:hertrust_features/core/utils/money.dart';
import 'package:hertrust_features/features/security/access_policy.dart';
import 'package:hertrust_features/core/services/receipt_service.dart';
import 'package:hertrust_features/features/orders/order_model.dart';
import 'package:hertrust_features/features/orders/order_item_model.dart';
import 'package:hertrust_features/features/orders/order_repository.dart';
import 'package:hertrust_features/features/orders/risk_service.dart';
import 'package:hertrust_features/features/orders/reminders_screen.dart';
import 'package:hertrust_features/features/payments/payment_model.dart';
import 'package:hertrust_features/features/payments/payment_repository.dart';
import 'package:hertrust_features/features/payments/payments_screen.dart';
import 'package:hertrust_features/features/security/auth_repository.dart'
    as security;

const sellerId = '00000000-0000-4000-8000-000000000001';
const customerId = '00000000-0000-4000-8000-000000000002';
const orderId = '00000000-0000-4000-8000-000000000003';
const requestId = '00000000-0000-4000-8000-000000000004';
OrderModel sample({
  OrderStatus status = OrderStatus.delivered,
  int paid = 1000,
}) => OrderModel(
  id: orderId,
  sellerId: sellerId,
  customerId: customerId,
  customerName: 'Test customer',
  status: status,
  total: 3250,
  deliveryCost: 250,
  otherCost: 100,
  advanceAmount: paid,
  createdAt: DateTime(2026, 11, 9),
  deliveredAt: status == OrderStatus.delivered ? DateTime(2026, 11, 9) : null,
  items: const [
    OrderItemModel(
      productName: 'Test product',
      quantity: 2,
      unitPrice: 1500,
      unitCost: 800,
    ),
  ],
);
Future<SupabaseClient> clientWithSession(MockClient transport) async {
  final client = SupabaseClient(
    'https://fixture.invalid',
    'fixture-publishable',
    httpClient: transport,
    authOptions: const AuthClientOptions(autoRefreshToken: false),
  );
  String encoded(Object value) =>
      base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
  final jwt =
      '${encoded({'alg': 'HS256', 'typ': 'JWT'})}.${encoded({'sub': sellerId, 'exp': 4102444800, 'role': 'authenticated'})}.fixture';
  await client.auth.recoverSession(
    jsonEncode({
      'access_token': jwt,
      'refresh_token': 'fixture',
      'expires_in': 3600,
      'token_type': 'bearer',
      'user': {
        'id': sellerId,
        'aud': 'authenticated',
        'role': 'authenticated',
        'created_at': '2026-11-09T00:00:00Z',
        'app_metadata': {},
        'user_metadata': {},
      },
    }),
  );
  return client;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('whole-rupee input rejects negative and fractional amounts', () {
    expect(MoneyUtils.tryParseRs('-500'), isNull);
    expect(MoneyUtils.tryParseRs('12.50'), isNull);
    expect(MoneyUtils.tryParseRs('Rs. 1,250.00'), 1250);
    expect(MoneyUtils.tryParseRs('12,50'), isNull);
  });
  test('business deep links require authenticated and unlocked PIN state', () {
    final user = User(
      id: sellerId,
      appMetadata: {},
      userMetadata: {},
      aud: 'authenticated',
      createdAt: '2026-11-09T00:00:00Z',
    );
    const signedOut = security.AuthState(hasCompletedOnboarding: true);
    expect(guardedLocation(signedOut, '/orders/new'), '/login');
    final setup = security.AuthState(user: user, hasCompletedOnboarding: true);
    expect(guardedLocation(setup, '/payments'), '/pin-setup');
    final locked = setup.copyWith(hasPinSet: true, isLocked: true);
    expect(guardedLocation(locked, '/customers'), '/pin-entry');
    expect(
      guardedLocation(
        locked.copyWith(isLocked: false, isLockedOut: true),
        '/business',
      ),
      '/pin-entry',
    );
    expect(
      guardedLocation(locked.copyWith(isLocked: false), '/orders'),
      isNull,
    );
  });
  test('delivery fee revenue, direct costs and overhead agree with existing Profit', () {
    final order = sample();
    expect(order.profit, 1300); // 3250 - 1600 - 250 - 100
    final delivered = deliveredOrders([
      order,
      order,
      sample(status: OrderStatus.cancelled),
    ]);
    expect(delivered, hasLength(1));
    final calculator = ProfitCalculator();
    expect(calculator.calculateSalesFromOrders(delivered), 3250);
    expect(calculator.calculateGrossProfitFromOrders(delivered), order.profit);
    expect(calculator.calculateNetProfit(order.profit, 500), 800);
    expect(
      outstandingBalance([order, order, sample(status: OrderStatus.cancelled)]),
      2250,
    );
    expect(deliveredOrders([sample(status: OrderStatus.packed)]), isEmpty);
  });
  test(
    'payment settlement changes balance without changing delivered revenue',
    () {
      expect(sample(paid: 3250).balanceDue, 0);
      expect(sample(paid: 3250).profit, sample(paid: 0).profit);
      final row = sample().toJson();
      row['paid_amount'] = 2000;
      expect(OrderModel.fromJson(row).balanceDue, 1250);
      expect(
        ReceiptService.generateTextReceipt(
          order: sample(),
          businessName: 'Test shop',
        ),
        contains('3,250'),
      );
    },
  );
  test('risk rules expose reasons and cap high risk', () {
    final high = RiskService.evaluate(
      isNewCustomer: true,
      isBlocked: true,
      customerTrustScore: 10,
      cancelledOrdersCount: 2,
      orderTotal: 6000,
      advanceAmount: 0,
      deliveryAddress: null,
    );
    expect(high.score, 100);
    expect(high.isHigh, isTrue);
    expect(high.recommendedAdvance, 3000);
    expect(high.reasons, isNotEmpty);
    final low = RiskService.evaluate(
      isNewCustomer: false,
      isBlocked: false,
      customerTrustScore: 80,
      cancelledOrdersCount: 0,
      orderTotal: 2000,
      advanceAmount: 1000,
      deliveryAddress: 'A complete test delivery address',
    );
    expect(low.score, 0);
    expect(low.isLow, isTrue);
  });
  test(
    'payment retries use the same RPC identifier and never direct insert',
    () async {
      final requests = <http.Request>[];
      final transport = MockClient((req) async {
        requests.add(req);
        expect(req.url.path, '/rest/v1/rpc/ht_record_payment');
        final body = jsonDecode(req.body) as Map;
        expect(body['p_request_id'], requestId);
        return http.Response(
          jsonEncode({
            'id': requestId,
            'seller_id': sellerId,
            'order_id': orderId,
            'amount': 250,
            'method': 'cash',
            'created_at': '2026-11-09T00:00:00Z',
          }),
          200,
          headers: {'content-type': 'application/json'},
          request: req,
        );
      });
      final client = await clientWithSession(transport);
      addTearDown(client.dispose);
      final repository = PaymentRepository(client);
      for (var i = 0; i < 2; i++) {
        await repository.recordPayment(
          orderId: orderId,
          amount: 250,
          method: PaymentMethod.cash,
          requestId: requestId,
        );
      }
      expect(requests, hasLength(2));
    },
  );
  test(
    'cloud failures are propagated instead of returning demo orders',
    () async {
      final client = await clientWithSession(
        MockClient((req) async {
          expect(req.url.queryParameters['seller_id'], 'eq.$sellerId');
          return http.Response(
            '{"message":"fixture failure","code":"42P01"}',
            400,
            headers: {'content-type': 'application/json'},
            request: req,
          );
        }),
      );
      addTearDown(client.dispose);
      await expectLater(
        OrderRepository(client).listOrders(),
        throwsA(isA<PostgrestException>()),
      );
    },
  );
  test('PIN lockout persists and cannot be bypassed with biometrics', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final client = await clientWithSession(
      MockClient((_) async => throw StateError('Unexpected network call')),
    );
    addTearDown(client.dispose);
    final repository = security.AuthRepository(client);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(await repository.setPin('abcd'), isFalse);
    expect(await repository.setPin('1234'), isTrue);
    for (var i = 0; i < 5; i++) {
      expect(await repository.verifyPin('9999'), isFalse);
    }
    expect(repository.currentState.isLockedOut, isTrue);
    expect(await repository.verifyPin('1234'), isFalse);
    expect(await repository.unlockWithBiometrics(), isFalse);
    repository.dispose();
    final restarted = security.AuthRepository(client);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(restarted.currentState.isLockedOut, isTrue);
    restarted.dispose();
  });
  testWidgets('Payments displays cloud failure distinctly from empty ledger', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          allOrdersProvider.overrideWith(
            (_) async => throw StateError('fixture'),
          ),
        ],
        child: const MaterialApp(home: PaymentsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Unable to load payments'), findsOneWidget);
    expect(find.text('No orders to track yet.'), findsNothing);
  });
  testWidgets(
    'Reminders uses actual outstanding orders and labels in-app scope',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            allOrdersProvider.overrideWith((_) async => [sample()]),
          ],
          child: const MaterialApp(home: RemindersScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('In-app reminders only'), findsOneWidget);
      expect(find.textContaining('Outstanding Rs. 2250'), findsOneWidget);
    },
  );
}
