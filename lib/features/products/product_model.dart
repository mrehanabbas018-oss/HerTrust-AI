import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../core/utils/money.dart';

/// Product data model for HerTrust AI.
///
/// Maps exactly to the `products` table in Supabase:
///   id uuid primary key default gen_random_uuid(),
///   seller_id uuid not null references sellers(id) on delete cascade,
///   name text not null,
///   cost_price int not null check (cost_price >= 0),
///   sell_price int not null check (sell_price >= 0),
///   active boolean default true,
///   created_at timestamptz default now()
///
/// All prices are stored in whole Pakistani Rupees (PKR) as integers.
class ProductModel {
  final String id;
  final String sellerId;
  final String name;

  /// Cost price in whole PKR (what the seller spends to make or acquire the product).
  /// A value of 0 is permitted for pure skill/services (e.g. tailoring, designing).
  final int costPrice;

  /// Selling price in whole PKR (what the customer pays).
  final int sellPrice;

  /// Whether this product is active.
  /// When false, the product is archived: it does not appear in new order forms,
  /// but existing orders and past records remain intact.
  final bool active;

  final DateTime createdAt;

  const ProductModel({
    required this.id,
    required this.sellerId,
    required this.name,
    required this.costPrice,
    required this.sellPrice,
    this.active = true,
    required this.createdAt,
  });

  // ---------------------------------------------------------------------------
  // Computed Financial Properties & Margin Metrics
  // ---------------------------------------------------------------------------

  /// Gross profit per unit in whole PKR: sellPrice - costPrice.
  /// Can be negative if selling price is set below cost.
  int get margin => sellPrice - costPrice;

  /// Margin as a percentage of the selling price: (margin / sellPrice) * 100.
  /// Returns 0.0 when sellPrice is zero or negative to prevent division by zero.
  double get marginPercent =>
      sellPrice > 0 ? (margin / sellPrice) * 100.0 : 0.0;

  /// True when selling price is less than cost price (financial loss).
  bool get isBelowCost => sellPrice > 0 && costPrice > sellPrice;

  /// True when cost price is zero (pure service or handcrafted skill).
  bool get isZeroCost => costPrice == 0;

  /// Amount lost per unit when selling below cost.
  int get lossAmount => isBelowCost ? (costPrice - sellPrice) : 0;

  /// Formatted selling price string, e.g. 'Rs. 2,400'.
  String get formattedSellPrice => MoneyUtils.formatRs(sellPrice);

  /// Formatted cost price string, e.g. 'Rs. 1,600'.
  String get formattedCostPrice => MoneyUtils.formatRs(costPrice);

  /// Formatted gross profit string, e.g. 'Rs. 800'.
  String get formattedMargin => MoneyUtils.formatRs(margin);

  /// Formatted loss string, e.g. 'Rs. 200'.
  String get formattedLoss => MoneyUtils.formatRs(lossAmount);

  /// Status badge descriptor for active / archived state.
  ProductBadge get badge =>
      active ? ProductBadge.active : ProductBadge.inactive;

  // ---------------------------------------------------------------------------
  // JSON serialisation — matches Supabase column names exactly.
  // ---------------------------------------------------------------------------

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      id: json['id'] as String? ?? '',
      sellerId: json['seller_id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      costPrice: _parseWholeRupees(json['cost_price']),
      sellPrice: _parseWholeRupees(json['sell_price']),
      active: (json['active'] as bool?) ?? true,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  static int _parseWholeRupees(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is num) return value.round();
    if (value is String) return MoneyUtils.parseRs(value);
    return 0;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'seller_id': sellerId,
      'name': name,
      'cost_price': costPrice,
      'sell_price': sellPrice,
      'active': active,
      'created_at': createdAt.toIso8601String(),
    };
  }

  /// Payload for INSERT — id and seller_id are assigned by DB/RLS.
  Map<String, dynamic> toInsertJson() {
    return {
      'name': name.trim(),
      'cost_price': costPrice,
      'sell_price': sellPrice,
      'active': active,
    };
  }

  /// Payload for UPDATE — only mutable product fields.
  Map<String, dynamic> toUpdateJson() {
    return {
      'name': name.trim(),
      'cost_price': costPrice,
      'sell_price': sellPrice,
      'active': active,
    };
  }

  ProductModel copyWith({
    String? id,
    String? sellerId,
    String? name,
    int? costPrice,
    int? sellPrice,
    bool? active,
    DateTime? createdAt,
  }) {
    return ProductModel(
      id: id ?? this.id,
      sellerId: sellerId ?? this.sellerId,
      name: name ?? this.name,
      costPrice: costPrice ?? this.costPrice,
      sellPrice: sellPrice ?? this.sellPrice,
      active: active ?? this.active,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() =>
      'ProductModel(id: $id, name: $name, sell: $sellPrice, cost: $costPrice, active: $active)';
}

// ---------------------------------------------------------------------------
// ProductBadge — Visual badge descriptor for active/archived state.
// ---------------------------------------------------------------------------

enum ProductBadge {
  /// Product is available for orders — green badge.
  active,

  /// Product is archived — slate grey badge.
  inactive;

  String get label {
    switch (this) {
      case ProductBadge.active:
        return 'Active';
      case ProductBadge.inactive:
        return 'Archived';
    }
  }

  Color get color {
    switch (this) {
      case ProductBadge.active:
        return AppConstants.statusDelivered; // Forest Green
      case ProductBadge.inactive:
        return AppConstants.statusCancelled; // Slate Grey
    }
  }

  Color get backgroundColor {
    switch (this) {
      case ProductBadge.active:
        return AppConstants.statusDeliveredBg;
      case ProductBadge.inactive:
        return AppConstants.statusCancelledBg;
    }
  }
}
