import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/theme/hertrust_theme.dart';
import '../../widgets/hertrust_ui.dart';
import '../../core/constants/app_colors.dart';

import 'product_form.dart';
import 'product_model.dart';
import 'product_repository.dart';

/// Professional Product Catalog Screen for HerTrust AI (Section 3).
///
/// Features:
/// - Instant search by product name.
/// - Segment filters: All, Active, Archived.
/// - Summary metric cards: Total Products, Active Catalog, Average Margin %.
/// - Real-time financial indicators on every card: Sell, Cost, Margin PKR & %.
/// - Below-cost warning tags and zero-cost service indicators.
/// - One-tap Edit and Safe Archiving (with confirmation dialog).
class ProductListScreen extends ConsumerStatefulWidget {
  const ProductListScreen({super.key});

  @override
  ConsumerState<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends ConsumerState<ProductListScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _activeFilter = 'all'; // 'all', 'active', 'archived'

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(allProductsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF9F8FC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: Navigator.canPop(context)
            ? IconButton(
                icon: const Icon(
                  Icons.arrow_back_rounded,
                  color: AppConstants.textDark,
                ),
                onPressed: () => context.pop(),
              )
            : null,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.inventory_2_rounded,
                color: AppColors.primary,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Product Catalog',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  productsAsync.maybeWhen(
                    data: (items) {
                      final activeCount = items.where((p) => p.active).length;
                      return '$activeCount Active Item${activeCount == 1 ? '' : 's'} • Section 3';
                    },
                    orElse: () => 'Section 3 • HerTrust AI',
                  ),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: ElevatedButton.icon(
              onPressed: () => _openProductForm(context),
              icon: const Icon(Icons.add, size: 16),
              label: const Text(
                '+ Product',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: HerTrustTheme.brandRoyalPurple,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openProductForm(context),
        backgroundColor: HerTrustTheme.brandRoyalPurple,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Add Product',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: productsAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppConstants.primaryPurple),
        ),
        error: (err, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                color: Colors.red,
                size: 40,
              ),
              const SizedBox(height: 12),
              Text(
                'Failed to load products: $err',
                style: const TextStyle(color: Colors.red),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => ref.refresh(allProductsProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
        data: (allProducts) {
          return _buildContent(allProducts);
        },
      ),
    );
  }

  Widget _buildContent(List<ProductModel> allProducts) {
    // Financial analytics summary
    final totalCount = allProducts.length;
    final activeProducts = allProducts.where((p) => p.active).toList();
    final archivedCount = totalCount - activeProducts.length;

    double avgMargin = 0.0;
    if (activeProducts.isNotEmpty) {
      final marginSum = activeProducts.fold<double>(
        0.0,
        (sum, p) => sum + p.marginPercent,
      );
      avgMargin = marginSum / activeProducts.length;
    }

    final belowCostCount = allProducts.where((p) => p.isBelowCost).length;

    // Filter by query and active tab
    final query = _searchController.text.trim().toLowerCase();
    final filtered = allProducts.where((p) {
      final matchesQuery =
          query.isEmpty ||
          p.name.toLowerCase().contains(query) ||
          p.formattedSellPrice.contains(query) ||
          p.formattedCostPrice.contains(query);

      if (!matchesQuery) return false;

      switch (_activeFilter) {
        case 'active':
          return p.active;
        case 'archived':
          return !p.active;
        case 'all':
        default:
          return true;
      }
    }).toList();

    return RefreshIndicator(
      color: AppConstants.primaryPurple,
      onRefresh: () async {
        ref.invalidate(allProductsProvider);
        ref.invalidate(productsProvider);
      },
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        children: [
          // KPI Metric Summary Strip
          LayoutBuilder(
            builder: (context, constraints) {
              final isCompact = constraints.maxWidth < 640;
              return GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: isCompact ? 2 : 4,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: isCompact ? 2.1 : 2.5,
                children: [
                  KpiStatTile(
                    label: 'ACTIVE',
                    value: '${activeProducts.length}',
                    color: HerTrustTheme.emeraldTeal,
                    badge: '$totalCount',
                    icon: Icons.check_circle_outline,
                  ),
                  KpiStatTile(
                    label: 'AVG MARGIN',
                    value: '${avgMargin.toStringAsFixed(0)}%',
                    color: HerTrustTheme.brandRoyalPurple,
                    icon: Icons.trending_up_rounded,
                  ),
                  KpiStatTile(
                    label: 'BELOW COST',
                    value: '$belowCostCount',
                    color: HerTrustTheme.statusRisk,
                    icon: Icons.warning_amber_rounded,
                  ),
                  KpiStatTile(
                    label: 'ARCHIVED',
                    value: '$archivedCount',
                    color: Colors.grey,
                    icon: Icons.archive_outlined,
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: 16),

          // Search Box
          _buildSearchBox(),

          const SizedBox(height: 12),

          // Filter Segment Chips
          _buildFilterChips(
            totalCount: totalCount,
            activeCount: activeProducts.length,
            archivedCount: archivedCount,
          ),

          const SizedBox(height: 14),

          // Product List or Empty State
          if (filtered.isEmpty)
            _buildEmptyState(hasProducts: allProducts.isNotEmpty)
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filtered.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final product = filtered[index];
                return _buildProductCard(product);
              },
            ),

          const SizedBox(height: 80), // Padding for FAB
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // KPI Metrics Strip
  // ---------------------------------------------------------------------------

  

  

  // ---------------------------------------------------------------------------
  // Search Box
  // ---------------------------------------------------------------------------

  Widget _buildSearchBox() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2DCEB)),
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          hintText: 'Search products by name or price...',
          hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13.5),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: AppConstants.primaryPurple,
            size: 20,
          ),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: Colors.grey,
                  ),
                  onPressed: () {
                    _searchController.clear();
                    setState(() {});
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 12,
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Filter Segment Chips
  // ---------------------------------------------------------------------------

  Widget _buildFilterChips({
    required int totalCount,
    required int activeCount,
    required int archivedCount,
  }) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildFilterChip('all', 'All Products', totalCount),
          const SizedBox(width: 8),
          _buildFilterChip('active', 'Active ($activeCount)', activeCount),
          const SizedBox(width: 8),
          _buildFilterChip(
            'archived',
            'Archived ($archivedCount)',
            archivedCount,
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String filterKey, String label, int count) {
    final isSelected = _activeFilter == filterKey;
    return GestureDetector(
      onTap: () => setState(() => _activeFilter = filterKey),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? AppConstants.primaryPurple : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? AppConstants.primaryPurple
                : const Color(0xFFE2DCEB),
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppConstants.primaryPurple.withValues(alpha: 0.25),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? Colors.white : const Color(0xFF475569),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Product Card
  // ---------------------------------------------------------------------------

  Widget _buildProductCard(ProductModel product) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: product.isBelowCost
              ? const Color(0xFFFEB2B2)
              : (product.active
                    ? const Color(0xFFE2DCEB)
                    : const Color(0xFFE2E8F0)),
          width: product.isBelowCost ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _openProductForm(context, product: product),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Row: Title, Status Chip, Warnings
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Product Avatar Icon
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: product.active
                          ? AppConstants.primaryPurple.withValues(alpha: 0.08)
                          : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      product.isZeroCost
                          ? Icons.design_services_outlined
                          : Icons.inventory_2_outlined,
                      size: 20,
                      color: product.active
                          ? AppConstants.primaryPurple
                          : const Color(0xFF94A3B8),
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Name & Category
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.name,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: product.active
                                ? const Color(0xFF0F172A)
                                : const Color(0xFF64748B),
                            decoration: product.active
                                ? null
                                : TextDecoration.lineThrough,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            // Status Badge
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: product.badge.backgroundColor,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                product.badge.label,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: product.badge.color,
                                ),
                              ),
                            ),

                            // Below Cost Warning Badge
                            if (product.isBelowCost)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF5F5),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: const Color(0xFFFEB2B2),
                                  ),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.warning_amber_rounded,
                                      size: 11,
                                      color: Color(0xFFDC2626),
                                    ),
                                    SizedBox(width: 3),
                                    Text(
                                      'Below Cost',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFFDC2626),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                            // Zero Cost Service Badge
                            if (product.isZeroCost)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF0FDF4),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: const Color(0xFFBBF7D0),
                                  ),
                                ),
                                child: const Text(
                                  '✨ 100% Margin (Service)',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF166534),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Quick Action Menu: Edit & Archive
                  PopupMenuButton<String>(
                    icon: const Icon(
                      Icons.more_vert_rounded,
                      size: 20,
                      color: Color(0xFF94A3B8),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    onSelected: (val) {
                      if (val == 'edit') {
                        _openProductForm(context, product: product);
                      } else if (val == 'toggle_archive') {
                        _confirmArchiveToggle(product);
                      }
                    },
                    itemBuilder: (ctx) => [
                      const PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(
                              Icons.edit_outlined,
                              size: 17,
                              color: AppConstants.primaryPurple,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Edit Product',
                              style: TextStyle(fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'toggle_archive',
                        child: Row(
                          children: [
                            Icon(
                              product.active
                                  ? Icons.archive_outlined
                                  : Icons.unarchive_outlined,
                              size: 17,
                              color: product.active
                                  ? const Color(0xFFE65100)
                                  : AppConstants.accentTeal,
                            ),
                            SizedBox(width: 8),
                            Text(
                              product.active
                                  ? 'Archive Product'
                                  : 'Restore Product',
                              style: const TextStyle(fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              const Divider(height: 18, color: Color(0xFFF1F5F9)),

              // Bottom Row: Selling Price, Cost Price, Margin
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Sell Price
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Sell Price',
                        style: TextStyle(
                          fontSize: 11,
                          color: Color(0xFF64748B),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        product.formattedSellPrice,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F9D8A),
                        ),
                      ),
                    ],
                  ),

                  // Cost Price
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Cost Price',
                        style: TextStyle(
                          fontSize: 11,
                          color: Color(0xFF64748B),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        product.costPrice == 0
                            ? 'Rs. 0 (Free)'
                            : product.formattedCostPrice,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF475569),
                        ),
                      ),
                    ],
                  ),

                  // Profit Margin
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: product.isBelowCost
                          ? const Color(0xFFFFF5F5)
                          : const Color(0xFFF3ECFA),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: product.isBelowCost
                            ? const Color(0xFFFEB2B2)
                            : AppConstants.primaryPurple.withValues(
                                alpha: 0.18,
                              ),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          product.isBelowCost ? 'Loss Margin' : 'Profit Margin',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: product.isBelowCost
                                ? const Color(0xFFDC2626)
                                : AppConstants.primaryPurple,
                          ),
                        ),
                        Text(
                          product.isBelowCost
                              ? '-${product.formattedLoss} (${product.marginPercent.toStringAsFixed(1)}%)'
                              : '+${product.formattedMargin} (${product.marginPercent.toStringAsFixed(0)}%)',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: product.isBelowCost
                                ? const Color(0xFFDC2626)
                                : AppConstants.primaryPurple,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Empty State
  // ---------------------------------------------------------------------------

  Widget _buildEmptyState({required bool hasProducts}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppConstants.primaryPurple.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.inventory_2_outlined,
              size: 36,
              color: AppConstants.primaryPurple,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            hasProducts
                ? 'No products match your search'
                : 'No products in catalog yet',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hasProducts
                ? 'Try searching by another name or reset filter chips.'
                : 'Add your stitched suits, food items, cosmetics, or services with live margin tracking.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: () {
              if (hasProducts) {
                _searchController.clear();
                setState(() => _activeFilter = 'all');
              } else {
                _openProductForm(context);
              }
            },
            icon: Icon(hasProducts ? Icons.filter_alt_off : Icons.add_rounded),
            label: Text(hasProducts ? 'Clear Filters' : 'Add First Product'),
            style: ElevatedButton.styleFrom(
              backgroundColor: HerTrustTheme.brandRoyalPurple,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Navigation & Actions
  // ---------------------------------------------------------------------------

  void _openProductForm(BuildContext context, {ProductModel? product}) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ProductFormScreen(product: product)),
    );

    if (result == true) {
      ref.invalidate(allProductsProvider);
      ref.invalidate(productsProvider);
    }
  }

  Future<void> _confirmArchiveToggle(ProductModel product) async {
    final willArchive = product.active;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(
              willArchive ? Icons.archive_outlined : Icons.unarchive_outlined,
              color: willArchive
                  ? const Color(0xFFE65100)
                  : AppConstants.accentTeal,
              size: 24,
            ),
            const SizedBox(width: 10),
            Text(willArchive ? 'Archive Product?' : 'Restore Product?'),
          ],
        ),
        content: Text(
          willArchive
              ? 'Archiving hides "${product.name}" from new orders. All past orders and customer receipts are safely preserved.'
              : 'Restore "${product.name}" so it appears in new order forms again?',
          style: const TextStyle(
            fontSize: 14,
            height: 1.4,
            color: AppConstants.textMuted,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppConstants.textMuted),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: willArchive
                  ? const Color(0xFFE65100)
                  : AppConstants.accentTeal,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(willArchive ? 'Archive' : 'Restore'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final repo = ref.read(productRepositoryProvider);
      if (willArchive) {
        await repo.archive(product.id);
      } else {
        await repo.unarchive(product.id);
      }
      ref.invalidate(allProductsProvider);
      ref.invalidate(productsProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              willArchive
                  ? 'Product "${product.name}" archived.'
                  : 'Product "${product.name}" restored.',
            ),
            backgroundColor: willArchive
                ? const Color(0xFF616161)
                : AppConstants.accentTeal,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    }
  }
}
