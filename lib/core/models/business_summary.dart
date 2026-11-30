import '../../features/orders/order_model.dart';
import 'delivered_order.dart';

/// A delivered order contributes to revenue once, regardless of payment count.
List<DeliveredOrder> deliveredOrders(Iterable<OrderModel> orders) {
  final unique = <String, DeliveredOrder>{};
  for (final order in orders) {
    if (order.status != OrderStatus.delivered || order.deliveredAt == null) {
      continue;
    }
    unique[order.id] = DeliveredOrder(
      id: order.id,
      date: order.deliveredAt!.toLocal(),
      totalAmount: order.total,
      productCost: order.itemsTotalCost,
      deliveryCost: order.deliveryCost,
      otherCost: order.otherCost,
      customerName: order.customerName,
      orderReference: order.id,
    );
  }
  return unique.values.toList();
}

int outstandingBalance(Iterable<OrderModel> orders) => {
  for (final order in orders)
    if (order.status != OrderStatus.cancelled) order.id: order.balanceDue,
}.values.fold(0, (sum, value) => sum + value);
