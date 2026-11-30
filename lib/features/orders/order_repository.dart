import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../core/supabase_client.dart';
import '../customers/customer_model.dart';
import '../payments/payment_model.dart';
import 'order_item_model.dart';
import 'order_model.dart';

final orderRepositoryProvider = Provider(
  (ref) => OrderRepository(ref.watch(supabaseClientProvider)),
);
final ordersListProvider = FutureProvider.autoDispose
    .family<List<OrderModel>, ({String? statusFilter, String? searchFilter})>((
      ref,
      filter,
    ) {
      ref.watch(sellerSessionProvider);
      return ref
          .watch(orderRepositoryProvider)
          .listOrders(status: filter.statusFilter, query: filter.searchFilter);
    });
final allOrdersProvider = FutureProvider.autoDispose((ref) {
  ref.watch(sellerSessionProvider);
  return ref.watch(orderRepositoryProvider).listOrders();
});
final orderDetailsProvider = FutureProvider.autoDispose
    .family<OrderModel?, String>((ref, id) {
      ref.watch(sellerSessionProvider);
      return ref.watch(orderRepositoryProvider).getOrderById(id);
    });

class OrderRepository {
  final SupabaseClient _client;
  OrderRepository(this._client);
  Future<List<OrderModel>> listOrders({String? status, String? query}) async {
    final rows = await sellerRows(
      _client,
      'orders',
      columns: '*, order_items(*)',
    );
    final q = query?.trim().toLowerCase() ?? '';
    return rows
        .map(OrderModel.fromJson)
        .where(
          (o) =>
              (status == null || status == 'all' || o.status.value == status) &&
              (q.isEmpty ||
                  (o.customerName ?? '').toLowerCase().contains(q) ||
                  (o.customerPhone ?? '').contains(q) ||
                  o.id.startsWith(q)),
        )
        .toList();
  }

  Future<OrderModel?> getOrderById(String id) async {
    final row = await _client
        .from('orders')
        .select('*, order_items(*)')
        .eq('seller_id', requireSeller(_client))
        .eq('id', id)
        .maybeSingle();
    return row == null ? null : OrderModel.fromJson(row);
  }

  Future<OrderModel> createOrderWithItems({
    required String customerId,
    CustomerModel? customer,
    required List<OrderItemModel> items,
    required DeliveryMethod deliveryMethod,
    String? deliveryAddress,
    required int deliveryCost,
    required int otherCost,
    required int advanceAmount,
    bool advanceConfirmed = false,
    PaymentMethod? advanceMethod,
    String? advanceReference,
    String? notes,
    String? requestId,
  }) async {
    requireSeller(_client);
    if (items.isEmpty ||
        items.any(
          (i) => i.quantity <= 0 || i.unitPrice < 0 || i.unitCost < 0,
        ) ||
        deliveryCost < 0 ||
        otherCost < 0 ||
        advanceAmount < 0) {
      throw ArgumentError('Use positive quantities and non-negative amounts.');
    }
    if ((advanceAmount > 0 && (!advanceConfirmed || advanceMethod == null)) ||
        (advanceAmount == 0 &&
            (advanceConfirmed ||
                advanceMethod != null ||
                advanceReference != null))) {
      throw ArgumentError(
        'Confirm actual advance collection and its payment method.',
      );
    }
    final total =
        items.fold<int>(0, (sum, i) => sum + i.lineTotal) + deliveryCost;
    if (total <= 0 || advanceAmount > total) {
      throw ArgumentError('Advance must not exceed a positive order total.');
    }
    // The approved migration supplies this atomic, idempotent RPC. Never fall
    // back to separate order/item/payment writes when it is not deployed.
    final data = await _client.rpc(
      'ht_create_order',
      params: {
        'p_request_id': requestId ?? const Uuid().v4(),
        'p_customer_id': customerId,
        'p_items': items
            .map(
              (i) => {
                'product_id': i.productId,
                'quantity': i.quantity,
                'unit_price': i.unitPrice,
                'unit_cost': i.unitCost,
              },
            )
            .toList(),
        'p_delivery_method': deliveryMethod.value,
        'p_address': deliveryAddress ?? customer?.address,
        'p_delivery_cost': deliveryCost,
        'p_other_cost': otherCost,
        'p_advance': advanceAmount,
        'p_advance_confirmed': advanceConfirmed,
        'p_advance_method': advanceMethod?.value,
        'p_advance_reference': advanceReference,
        'p_notes': notes,
      },
    );
    return OrderModel.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<void> updateOrderStatus(String id, OrderStatus status) async {
    requireSeller(_client);
    await _client.rpc(
      'ht_set_order_status',
      params: {'p_order_id': id, 'p_status': status.value},
    );
  }

  Future<int> orderCountForCustomer(String id) async =>
      (await listOrders()).where((o) => o.customerId == id).length;
  Future<List<OrderModel>> recentOrdersForCustomer(
    String id, {
    int limit = 5,
  }) async => (await listOrders())
      .where((o) => o.customerId == id)
      .take(limit)
      .toList();
  Future<void> setDueDates(
    String id,
    DateTime? paymentDue,
    DateTime? deliveryDue,
  ) async {
    requireSeller(_client);
    await _client.rpc(
      'ht_set_due_dates',
      params: {
        'p_order_id': id,
        'p_payment_due': paymentDue?.toUtc().toIso8601String(),
        'p_delivery_due': deliveryDue?.toUtc().toIso8601String(),
      },
    );
  }
}
