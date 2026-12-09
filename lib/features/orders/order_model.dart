import 'order_item_model.dart';

/// Supported order status states according to Supabase enum `order_status` (A5):
/// new -> confirmed -> packed -> delivered, with cancelled allowed from any state except delivered.
enum OrderStatus {
  newOrder('new', 'New'),
  confirmed('confirmed', 'Confirmed'),
  packed('packed', 'Packed'),
  delivered('delivered', 'Delivered'),
  cancelled('cancelled', 'Cancelled');

  final String value;
  final String label;
  const OrderStatus(this.value, this.label);

  static OrderStatus fromString(String val) {
    switch (val.toLowerCase().trim()) {
      case 'confirmed':
        return OrderStatus.confirmed;
      case 'packed':
        return OrderStatus.packed;
      case 'delivered':
        return OrderStatus.delivered;
      case 'cancelled':
      case 'canceled':
        return OrderStatus.cancelled;
      case 'new':
      case 'neworder':
      case 'new_order':
      default:
        return OrderStatus.newOrder;
    }
  }

  /// Whether this order can transition to cancelled
  bool get canCancel =>
      this != OrderStatus.delivered && this != OrderStatus.cancelled;

  /// Returns the next sequential milestone in the order lifecycle, or null if complete.
  OrderStatus? get nextStatus {
    switch (this) {
      case OrderStatus.newOrder:
        return OrderStatus.confirmed;
      case OrderStatus.confirmed:
        return OrderStatus.packed;
      case OrderStatus.packed:
        return OrderStatus.delivered;
      case OrderStatus.delivered:
      case OrderStatus.cancelled:
        return null;
    }
  }

  String get nextActionLabel {
    switch (this) {
      case OrderStatus.newOrder:
        return 'Mark as Confirmed';
      case OrderStatus.confirmed:
        return 'Mark as Packed';
      case OrderStatus.packed:
        return 'Mark as Delivered';
      case OrderStatus.delivered:
        return 'Completed';
      case OrderStatus.cancelled:
        return 'Cancelled';
    }
  }
}

/// Delivery method according to Supabase enum `delivery_method` (A5):
/// courier, pickup_point, customer_collects, seller_delivers
enum DeliveryMethod {
  courier('courier', 'Courier / Rider (Trax, Bykea, TCS)'),
  pickupPoint('pickup_point', 'Designated Safe Pickup Point'),
  customerCollects('customer_collects', 'Customer Collects from Store'),
  sellerDelivers('seller_delivers', 'Self / Seller Hand Delivery');

  final String value;
  final String label;
  const DeliveryMethod(this.value, this.label);

  static DeliveryMethod fromString(String val) {
    switch (val.toLowerCase().trim()) {
      case 'pickup_point':
      case 'pickuppoint':
        return DeliveryMethod.pickupPoint;
      case 'customer_collects':
      case 'customercollects':
        return DeliveryMethod.customerCollects;
      case 'seller_delivers':
      case 'sellerdelivers':
        return DeliveryMethod.sellerDelivers;
      case 'courier':
      default:
        return DeliveryMethod.courier;
    }
  }
}

/// Payment status according to Supabase enum `payment_status` (A5):
/// unpaid, partial, paid
enum PaymentStatus {
  unpaid('unpaid', 'Unpaid'),
  partial('partial', 'Partial Advance'),
  paid('paid', 'Fully Paid');

  final String value;
  final String label;
  const PaymentStatus(this.value, this.label);

  static PaymentStatus fromString(String val) {
    switch (val.toLowerCase().trim()) {
      case 'partial':
        return PaymentStatus.partial;
      case 'paid':
        return PaymentStatus.paid;
      case 'unpaid':
      default:
        return PaymentStatus.unpaid;
    }
  }
}

/// Complete Order Data Model mapping to Supabase `orders` table (A5).
class OrderModel {
  final String id;
  final String sellerId;
  final String customerId;

  // Joined Customer Information (for friendly listing and details)
  final String? customerName;
  final String? customerPhone;

  final OrderStatus status;
  final DeliveryMethod deliveryMethod;
  final String? deliveryAddress;

  /// Stored in whole Pakistani Rupees (PKR)
  final int deliveryCost;
  final int otherCost;
  final int advanceAmount;

  /// Total formula: sum(quantity * unit_price) + delivery_cost
  final int total;

  final PaymentStatus paymentStatus;

  /// AI / Rule-based risk scoring (0-100)
  final int riskScore;
  final String riskLevel; // 'low', 'medium', 'high'
  final List<String> riskReasons;

  final String? notes;
  final DateTime createdAt;
  final DateTime? deliveredAt;
  final DateTime? paymentDueAt;
  final DateTime? deliveryDueAt;

  /// Line items belonging to this order
  final List<OrderItemModel> items;

  const OrderModel({
    required this.id,
    required this.sellerId,
    required this.customerId,
    this.customerName,
    this.customerPhone,
    this.status = OrderStatus.newOrder,
    this.deliveryMethod = DeliveryMethod.courier,
    this.deliveryAddress,
    this.deliveryCost = 0,
    this.otherCost = 0,
    this.advanceAmount = 0,
    required this.total,
    this.paymentStatus = PaymentStatus.unpaid,
    this.riskScore = 0,
    this.riskLevel = 'low',
    this.riskReasons = const [],
    this.notes,
    required this.createdAt,
    this.deliveredAt,
    this.paymentDueAt,
    this.deliveryDueAt,
    this.items = const [],
  });

  // ---------------------------------------------------------------------------
  // Domain Financial Calculations (Required Formulas)
  // ---------------------------------------------------------------------------

  /// Items Subtotal: sum(quantity * unit_price)
  int get itemsSubtotal => items.fold(0, (sum, item) => sum + item.lineTotal);

  /// Items Total Cost: sum(quantity * unit_cost)
  int get itemsTotalCost => items.fold(0, (sum, item) => sum + item.lineCost);

  /// User formula:
  /// profit = sum(quantity * (unit_price - unit_cost)) - other_cost - delivery_cost
  int get profit {
    return total - itemsTotalCost - otherCost - deliveryCost;
  }

  /// Outstanding balance due on delivery (COD balance)
  int get balanceDue => (total - advanceAmount).clamp(0, total);

  /// Total count of physical units in this order
  int get totalItemQuantity =>
      items.fold(0, (sum, item) => sum + item.quantity);

  // ---------------------------------------------------------------------------
  // JSON Serializers
  // ---------------------------------------------------------------------------

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    // Check for joined customer data
    String? cName;
    String? cPhone;
    if (json['customers'] != null && json['customers'] is Map) {
      cName = json['customers']['name'] as String?;
      cPhone = json['customers']['phone'] as String?;
    } else {
      cName = json['customer_name'] as String?;
      cPhone = json['customer_phone'] as String?;
    }

    // Parse items if present
    List<OrderItemModel> itemsList = [];
    if (json['order_items'] != null && json['order_items'] is List) {
      itemsList = (json['order_items'] as List)
          .map((i) => OrderItemModel.fromJson(i as Map<String, dynamic>))
          .toList();
    }

    // Parse risk reasons array
    List<String> reasons = [];
    if (json['risk_reasons'] != null && json['risk_reasons'] is List) {
      reasons = (json['risk_reasons'] as List)
          .map((r) => r.toString())
          .toList();
    }

    return OrderModel(
      id: json['id'] as String,
      sellerId: json['seller_id'] as String,
      customerId: json['customer_id'] as String,
      customerName: cName,
      customerPhone: cPhone,
      status: OrderStatus.fromString(json['status'] as String? ?? 'new'),
      deliveryMethod: DeliveryMethod.fromString(
        json['delivery_method'] as String? ?? 'courier',
      ),
      deliveryAddress: json['delivery_address'] as String?,
      deliveryCost: (json['delivery_cost'] as num?)?.toInt() ?? 0,
      otherCost: (json['other_cost'] as num?)?.toInt() ?? 0,
      advanceAmount:
          (json['paid_amount'] as num?)?.toInt() ??
          (json['advance_amount'] as num?)?.toInt() ??
          0,
      total: (json['total'] as num?)?.toInt() ?? 0,
      paymentStatus: PaymentStatus.fromString(
        json['payment_status'] as String? ?? 'unpaid',
      ),
      riskScore: (json['risk_score'] as num?)?.toInt() ?? 0,
      riskLevel: (json['risk_level'] as String?) ?? 'low',
      riskReasons: reasons,
      notes: json['notes'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
      deliveredAt: json['delivered_at'] != null
          ? DateTime.parse(json['delivered_at'] as String)
          : null,
      items: itemsList,
      paymentDueAt: DateTime.tryParse(json['payment_due_at'] as String? ?? '')
          ?.toLocal(),
      deliveryDueAt: DateTime.tryParse(json['delivery_due_at'] as String? ?? '')
          ?.toLocal(),
    );
  }

  Map<String, dynamic> toJson({bool includeId = true}) {
    return {
      if (includeId) 'id': id,
      'seller_id': sellerId,
      'customer_id': customerId,
      'status': status.value,
      'delivery_method': deliveryMethod.value,
      if (deliveryAddress != null) 'delivery_address': deliveryAddress,
      'delivery_cost': deliveryCost,
      'other_cost': otherCost,
      'advance_amount': advanceAmount,
      'total': total,
      'payment_status': paymentStatus.value,
      'risk_score': riskScore,
      'risk_level': riskLevel,
      'risk_reasons': riskReasons,
      if (notes != null) 'notes': notes,
      'created_at': createdAt.toIso8601String(),
      if (deliveredAt != null) 'delivered_at': deliveredAt!.toIso8601String(),
      if (paymentDueAt != null)
        'payment_due_at': paymentDueAt!.toUtc().toIso8601String(),
      if (deliveryDueAt != null)
        'delivery_due_at': deliveryDueAt!.toUtc().toIso8601String(),
    };
  }

  OrderModel copyWith({
    String? id,
    String? sellerId,
    String? customerId,
    String? customerName,
    String? customerPhone,
    OrderStatus? status,
    DeliveryMethod? deliveryMethod,
    String? deliveryAddress,
    int? deliveryCost,
    int? otherCost,
    int? advanceAmount,
    int? total,
    PaymentStatus? paymentStatus,
    int? riskScore,
    String? riskLevel,
    List<String>? riskReasons,
    String? notes,
    DateTime? createdAt,
    DateTime? deliveredAt,
    List<OrderItemModel>? items,
  }) {
    return OrderModel(
      id: id ?? this.id,
      sellerId: sellerId ?? this.sellerId,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      status: status ?? this.status,
      deliveryMethod: deliveryMethod ?? this.deliveryMethod,
      deliveryAddress: deliveryAddress ?? this.deliveryAddress,
      deliveryCost: deliveryCost ?? this.deliveryCost,
      otherCost: otherCost ?? this.otherCost,
      advanceAmount: advanceAmount ?? this.advanceAmount,
      total: total ?? this.total,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      riskScore: riskScore ?? this.riskScore,
      riskLevel: riskLevel ?? this.riskLevel,
      riskReasons: riskReasons ?? this.riskReasons,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      items: items ?? this.items,
      paymentDueAt: paymentDueAt,
      deliveryDueAt: deliveryDueAt,
    );
  }
}
