import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:hertrust_features/features/orders/order_repository.dart';
import 'package:hertrust_features/features/orders/order_model.dart';
import 'package:hertrust_features/features/orders/order_item_model.dart';
import 'package:hertrust_features/features/payments/payment_model.dart';

import 'business_integration_test.dart' as fixture;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'advance requires actual collection confirmation and a method before RPC',
    () async {
      final requests = <http.Request>[];
      final client = await fixture.clientWithSession(
        MockClient((request) async {
          requests.add(request);
          return http.Response(
            jsonEncode(fixture.sample().toJson()),
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }),
      );
      addTearDown(client.dispose);
      final repo = OrderRepository(client);
      Future<OrderModel> create({
        int advance = 100,
        bool confirmed = false,
        PaymentMethod? method,
      }) => repo.createOrderWithItems(
        customerId: fixture.customerId,
        requestId: fixture.requestId,
        items: const [
          OrderItemModel(
            productId: fixture.orderId,
            productName: 'Product',
            quantity: 1,
            unitPrice: 1000,
            unitCost: 100,
          ),
        ],
        deliveryMethod: DeliveryMethod.courier,
        deliveryCost: 0,
        otherCost: 0,
        advanceAmount: advance,
        advanceConfirmed: confirmed,
        advanceMethod: method,
      );
      await expectLater(create(), throwsArgumentError);
      await expectLater(create(confirmed: true), throwsArgumentError);
      await expectLater(
        create(method: PaymentMethod.values.first),
        throwsArgumentError,
      );
      expect(requests, isEmpty);
      final method = PaymentMethod.values.firstWhere(
        (m) => m.value == 'jazzcash',
      );
      await create(confirmed: true, method: method);
      await create(confirmed: true, method: method);
      expect(requests, hasLength(2));
      for (final request in requests) {
        expect(request.url.path, '/rest/v1/rpc/ht_create_order');
        final body = jsonDecode(request.body) as Map;
        expect(body['p_request_id'], fixture.requestId);
        expect(body['p_advance_confirmed'], true);
        expect(body['p_advance_method'], 'jazzcash');
        expect(body['p_advance'], 100);
      }
      await create(advance: 0);
      final unpaid = jsonDecode(requests.last.body) as Map;
      expect(unpaid['p_advance_confirmed'], false);
      expect(unpaid['p_advance_method'], isNull);
    },
  );
}
