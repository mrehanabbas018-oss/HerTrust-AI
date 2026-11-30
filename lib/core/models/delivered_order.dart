/// Represents a delivered order for revenue, cost, and profit calculations.
/// Prepared as a clean, reusable contract for integration with the upcoming Orders module.
class DeliveredOrder {
  final String id;
  final DateTime date;
  final int totalAmount;
  final int productCost;
  final int deliveryCost;
  final int otherCost;
  final String? customerName;
  final String? orderReference;

  const DeliveredOrder({
    required this.id,
    required this.date,
    required this.totalAmount,
    this.productCost = 0,
    this.deliveryCost = 0,
    this.otherCost = 0,
    this.customerName,
    this.orderReference,
  });

  /// Total direct costs incurred for this specific order
  int get totalOrderCost => productCost + deliveryCost + otherCost;

  /// Direct profit from this order before overhead/business expenses
  int get orderProfit => totalAmount - totalOrderCost;

  factory DeliveredOrder.fromJson(Map<String, dynamic> json) {
    return DeliveredOrder(
      id: json['id'] as String? ?? '',
      date: json['delivered_at'] != null
          ? DateTime.parse(json['delivered_at'] as String).toLocal()
          : (json['date'] != null
                ? DateTime.parse(json['date'] as String).toLocal()
                : DateTime.now()),
      totalAmount:
          (json['total_amount'] as num?)?.toInt() ??
          (json['total'] as num?)?.toInt() ??
          0,
      productCost: (json['product_cost'] as num?)?.toInt() ?? 0,
      deliveryCost: (json['delivery_cost'] as num?)?.toInt() ?? 0,
      otherCost: (json['other_cost'] as num?)?.toInt() ?? 0,
      customerName: json['customer_name'] as String?,
      orderReference: json['order_reference'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'delivered_at': date.toUtc().toIso8601String(),
      'total_amount': totalAmount,
      'product_cost': productCost,
      'delivery_cost': deliveryCost,
      'other_cost': otherCost,
      if (customerName != null) 'customer_name': customerName,
      if (orderReference != null) 'order_reference': orderReference,
    };
  }
}
