/// Customer data model for HerTrust AI.
///
/// Maps exactly to the `customers` table defined in supabase/schema.sql (A5):
///   id uuid, seller_id uuid, name text, phone text, address text,
///   trust_score int default 50, blocked boolean default false, created_at timestamptz
///
/// Trust score (0–100) interpretation:
///   0–39   → High risk   (red badge)
///   40–69  → Medium risk (amber badge)
///   70–100 → Low risk    (green badge)
class CustomerModel {
  final String id;
  final String sellerId;
  final String name;

  /// Normalised phone (digits only or +92… for international).
  final String phone;

  final String? address;

  /// 0–100; higher is more trustworthy. Starts at 50 for new customers.
  final int trustScore;

  /// When true the customer is archived / blocked (soft-delete).
  final bool blocked;

  final DateTime createdAt;

  /// Number of orders placed by this customer.
  /// NOT stored in the DB; populated by the repository via a join / count.
  final int orderCount;

  const CustomerModel({
    required this.id,
    required this.sellerId,
    required this.name,
    required this.phone,
    this.address,
    this.trustScore = 50,
    this.blocked = false,
    required this.createdAt,
    this.orderCount = 0,
  });

  // ---------------------------------------------------------------------------
  // JSON serialisation — matches Supabase column names exactly.
  // ---------------------------------------------------------------------------

  factory CustomerModel.fromJson(Map<String, dynamic> json) {
    return CustomerModel(
      id: json['id'] as String,
      sellerId: json['seller_id'] as String,
      name: json['name'] as String,
      phone: json['phone'] as String,
      address: json['address'] as String?,
      trustScore: (json['trust_score'] as num?)?.toInt() ?? 50,
      blocked: (json['blocked'] as bool?) ?? false,
      createdAt: DateTime.parse(json['created_at'] as String),
      // Populated if the query includes a count alias.
      orderCount: (json['order_count'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'seller_id': sellerId,
      'name': name,
      'phone': phone,
      if (address != null) 'address': address,
      'trust_score': trustScore,
      'blocked': blocked,
      'created_at': createdAt.toIso8601String(),
    };
  }

  /// Payload for INSERT (no id / seller_id — filled by DB / RLS).
  Map<String, dynamic> toInsertJson() {
    return {
      'name': name,
      'phone': phone,
      if (address != null && address!.isNotEmpty) 'address': address,
      'trust_score': trustScore,
      'blocked': blocked,
    };
  }

  /// Payload for UPDATE (only mutable fields).
  Map<String, dynamic> toUpdateJson() {
    return {
      'name': name,
      'phone': phone,
      'address': address,
      'trust_score': trustScore,
      'blocked': blocked,
    };
  }

  CustomerModel copyWith({
    String? id,
    String? sellerId,
    String? name,
    String? phone,
    String? address,
    int? trustScore,
    bool? blocked,
    DateTime? createdAt,
    int? orderCount,
  }) {
    return CustomerModel(
      id: id ?? this.id,
      sellerId: sellerId ?? this.sellerId,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      trustScore: trustScore ?? this.trustScore,
      blocked: blocked ?? this.blocked,
      createdAt: createdAt ?? this.createdAt,
      orderCount: orderCount ?? this.orderCount,
    );
  }

  // ---------------------------------------------------------------------------
  // Convenience helpers
  // ---------------------------------------------------------------------------

  /// Risk level derived from trust score.
  TrustLevel get trustLevel {
    if (trustScore >= 70) return TrustLevel.low;
    if (trustScore >= 40) return TrustLevel.medium;
    return TrustLevel.high;
  }

  @override
  String toString() =>
      'CustomerModel(id: $id, name: $name, phone: $phone, trustScore: $trustScore)';
}

/// Risk level enum derived from the customer's trust score.
enum TrustLevel {
  /// trustScore 70–100 → green badge.
  low,

  /// trustScore 40–69 → amber badge.
  medium,

  /// trustScore 0–39 → red badge.
  high,
}
