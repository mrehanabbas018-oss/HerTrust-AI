class DeliveryRecord {
  final String? id;
  final String? sellerId;
  final String? orderId;
  final String customerName;
  final String customerPhone;
  final String address;
  final String items;
  final DateTime deliveryTime;
  final String deliveryMethod;
  final Set<int> completedSteps;
  final DateTime? createdAt;

  DeliveryRecord({
    this.id,
    this.sellerId,
    this.orderId,
    required this.customerName,
    required this.customerPhone,
    required this.address,
    required this.items,
    required this.deliveryTime,
    this.deliveryMethod = 'Courier or rider',
    Set<int> completedSteps = const {},
    this.createdAt,
  }) : completedSteps = Set.unmodifiable(completedSteps);

  /// Whether this record is only stored in temporary session memory
  /// (i.e. not permanently persisted to Supabase database).
  bool get isSessionOnly => id == null || id!.startsWith('session-');

  factory DeliveryRecord.fromJson(Map<String, dynamic> json) {
    final rawSteps = json['completed_steps'] as List<dynamic>? ?? [];
    final steps = rawSteps.map((s) => (s as num).toInt()).toSet();

    return DeliveryRecord(
      id: json['id'] as String?,
      sellerId: json['seller_id'] as String?,
      orderId: json['order_id'] as String?,
      customerName: json['customer_name'] as String? ?? '',
      customerPhone: json['customer_phone'] as String? ?? '',
      address: json['delivery_address'] as String? ?? '',
      items: json['order_items'] as String? ?? '',
      deliveryTime: json['delivery_time'] != null
          ? DateTime.parse(json['delivery_time'] as String).toLocal()
          : DateTime.now(),
      deliveryMethod: json['delivery_method'] as String? ?? 'Courier or rider',
      completedSteps: steps,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String).toLocal()
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (orderId != null && orderId!.trim().isNotEmpty)
        'order_id': orderId!.trim(),
      'customer_name': customerName,
      'customer_phone': customerPhone,
      'delivery_address': address,
      'order_items': items,
      'delivery_time': deliveryTime.toUtc().toIso8601String(),
      'delivery_method': deliveryMethod,
      'completed_steps': completedSteps.toList()..sort(),
    };
  }

  DeliveryRecord copyWith({
    String? id,
    String? sellerId,
    String? orderId,
    String? customerName,
    String? customerPhone,
    String? address,
    String? items,
    DateTime? deliveryTime,
    String? deliveryMethod,
    Set<int>? completedSteps,
    DateTime? createdAt,
  }) {
    return DeliveryRecord(
      id: id ?? this.id,
      sellerId: sellerId ?? this.sellerId,
      orderId: orderId ?? this.orderId,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      address: address ?? this.address,
      items: items ?? this.items,
      deliveryTime: deliveryTime ?? this.deliveryTime,
      deliveryMethod: deliveryMethod ?? this.deliveryMethod,
      completedSteps: completedSteps ?? this.completedSteps,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
