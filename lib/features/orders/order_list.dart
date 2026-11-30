import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/money.dart';
import '../../widgets/status_chip.dart';
import 'order_model.dart';
import 'order_repository.dart';

/// Professional Order Directory screen with:
/// - Filter chips (All, New, Confirmed, Packed, Delivered, Cancelled)
/// - Instant search by customer name, phone, or order ID
/// - KPI metric summary strip
/// - Animated card borders and hover transitions
/// - Color-coded status chip, payment chip, and risk chip on every row
class OrderListScreen extends ConsumerStatefulWidget {
  const OrderListScreen({super.key});

  @override
  ConsumerState<OrderListScreen> createState() => _OrderListScreenState();
}

class _OrderListScreenState extends ConsumerState<OrderListScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedStatus = 'all';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onStatusChanged(String status) {
    setState(() => _selectedStatus = status);
  }

  @override
  Widget build(BuildContext context) {
    final filter = (
      statusFilter: _selectedStatus == 'all' ? null : _selectedStatus,
      searchFilter: _searchController.text.trim().isEmpty
          ? null
          : _searchController.text.trim(),
    );

    final ordersAsync = ref.watch(ordersListProvider(filter));

    return Scaffold(
      backgroundColor: const Color(0xFFF9F8FC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppConstants.primaryPurple.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.shopping_bag_rounded,
                color: AppConstants.primaryPurple,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Orders Hub',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1A1423),
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  'Fast Order Tracking & Status Engine',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF665E73),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: ElevatedButton.icon(
              onPressed: () async {
                final created = await context.push('/orders/new');
                if (created == true) {
                  ref.invalidate(ordersListProvider);
                }
              },
              icon: const Icon(Icons.add_shopping_cart_rounded, size: 18),
              label: const Text(
                'New Order',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppConstants.primaryPurple,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: const Color(0xFFECE7F3), height: 1),
        ),
      ),
      body: RefreshIndicator(
        color: AppConstants.primaryPurple,
        onRefresh: () async {
          ref.invalidate(ordersListProvider);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Executive KPI Summary Bar
              ordersAsync.maybeWhen(
                data: (orders) => _buildKpiSummaryBar(orders),
                orElse: () => const SizedBox.shrink(),
              ),
              const SizedBox(height: 16),

              // 2. Search & Filter Box
              _buildSearchAndFilters(),
              const SizedBox(height: 16),

              // 3. Orders List
              ordersAsync.when(
                data: (orders) {
                  if (orders.isEmpty) {
                    return _buildEmptyState();
                  }
                  return ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: orders.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final order = orders[index];
                      return _OrderCard(
                        order: order,
                        onTap: () async {
                          await context.push('/orders/${order.id}');
                          ref.invalidate(ordersListProvider);
                        },
                      );
                    },
                  );
                },
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 80),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: AppConstants.primaryPurple,
                    ),
                  ),
                ),
                error: (err, _) =>
                    Center(child: Text('Error loading orders: $err')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // KPI Metrics Summary
  // ---------------------------------------------------------------------------

  Widget _buildKpiSummaryBar(List<OrderModel> orders) {
    final totalCount = orders.length;
    final deliveredCount = orders
        .where((o) => o.status == OrderStatus.delivered)
        .length;
    final activeCount = orders
        .where(
          (o) =>
              o.status != OrderStatus.delivered &&
              o.status != OrderStatus.cancelled,
        )
        .length;
    final totalRevenue = orders.fold(0, (sum, o) => sum + o.total);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 640;
        return GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: isCompact ? 2 : 4,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: isCompact ? 2.2 : 2.5,
          children: [
            _buildStatCard(
              'Total Orders',
              '$totalCount',
              Icons.receipt_long_rounded,
              AppConstants.primaryPurple,
            ),
            _buildStatCard(
              'Active / Packing',
              '$activeCount',
              Icons.hourglass_top_rounded,
              const Color(0xFFE65100),
            ),
            _buildStatCard(
              'Delivered',
              '$deliveredCount',
              Icons.verified_rounded,
              AppConstants.accentTeal,
            ),
            _buildStatCard(
              'Total Revenue',
              formatRs(totalRevenue),
              Icons.payments_rounded,
              const Color(0xFF0F9D8A),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatCard(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2DCEB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF665E73),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1A1423),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Search & Filter Box
  // ---------------------------------------------------------------------------

  Widget _buildSearchAndFilters() {
    final statusFilters = [
      ('all', 'All'),
      ('new', 'New'),
      ('confirmed', 'Confirmed'),
      ('packed', 'Packed'),
      ('delivered', 'Delivered'),
      ('cancelled', 'Cancelled'),
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2DCEB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Search Input
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontSize: 13.5),
            decoration: InputDecoration(
              hintText: 'Search by customer name, phone, or order #...',
              hintStyle: const TextStyle(
                color: Color(0xFF888194),
                fontSize: 13,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: Color(0xFF665E73),
                size: 20,
              ),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                    )
                  : null,
              filled: true,
              fillColor: const Color(0xFFF9F8FC),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFFE2DCEB)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(
                  color: AppConstants.primaryPurple,
                  width: 2,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Horizontal Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: statusFilters.map((sf) {
                final isSelected = _selectedStatus == sf.$1;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(sf.$2),
                    selected: isSelected,
                    onSelected: (_) => _onStatusChanged(sf.$1),
                    backgroundColor: const Color(0xFFF3ECFA)
                        .withValues(alpha: 0.4),
                    selectedColor: AppConstants.primaryPurple,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.w500,
                      color: isSelected
                          ? Colors.white
                          : const Color(0xFF665E73),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(
                        color: isSelected
                            ? AppConstants.primaryPurple
                            : const Color(0xFFE2DCEB),
                      ),
                    ),
                    showCheckmark: false,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2DCEB)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppConstants.primaryPurple.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.shopping_bag_outlined,
              color: AppConstants.primaryPurple,
              size: 40,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'No orders found',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: Color(0xFF1A1423),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'No orders match your filter criteria or search query.',
            style: TextStyle(fontSize: 12.5, color: Color(0xFF665E73)),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: () async {
              final created = await context.push('/orders/new');
              if (created == true) ref.invalidate(ordersListProvider);
            },
            icon: const Icon(Icons.add, size: 16),
            label: const Text('Create First Order'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppConstants.primaryPurple,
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
}

/// Order Card Widget with hover elevation, colorful left status border,
/// and instant status chips.
class _OrderCard extends StatefulWidget {
  final OrderModel order;
  final VoidCallback onTap;

  const _OrderCard({required this.order, required this.onTap});

  @override
  State<_OrderCard> createState() => _OrderCardState();
}

class _OrderCardState extends State<_OrderCard> {
  bool _isHovered = false;

  Color get _statusAccentColor {
    switch (widget.order.status) {
      case OrderStatus.newOrder:
        return AppConstants.statusNew;
      case OrderStatus.confirmed:
        return AppConstants.statusConfirmed;
      case OrderStatus.packed:
        return AppConstants.statusPacked;
      case OrderStatus.delivered:
        return AppConstants.statusDelivered;
      case OrderStatus.cancelled:
        return AppConstants.statusCancelled;
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final orderRef = order.id.length > 8 ? order.id.substring(0, 8) : order.id;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        transform: Matrix4.translationValues(0, _isHovered ? -2 : 0, 0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _isHovered
                ? _statusAccentColor.withValues(alpha: 0.5)
                : const Color(0xFFE2DCEB),
            width: _isHovered ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: _isHovered
                  ? _statusAccentColor.withValues(alpha: 0.1)
                  : Colors.black.withValues(alpha: 0.02),
              blurRadius: _isHovered ? 12 : 6,
              offset: Offset(0, _isHovered ? 4 : 2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(13),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Colorful Left Status Indicator Border
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: _isHovered ? 6 : 4,
                  color: _statusAccentColor,
                ),

                // Card Main Content
                Expanded(
                  child: InkWell(
                    onTap: widget.onTap,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Top Row: Customer & Order ID
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Row(
                                  children: [
                                    Text(
                                      order.customerName ?? 'Customer',
                                      style: const TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF1A1423),
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '#$orderRef',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF888194),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                formatRs(order.total),
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF1A1423),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),

                          // Items count & Date
                          Row(
                            children: [
                              Text(
                                '${order.totalItemQuantity} items • ${DateUtilsHelper.formatDate(order.createdAt)}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: Color(0xFF665E73),
                                ),
                              ),
                              const Spacer(),
                              Text(
                                'Profit: ${formatRs(order.profit)}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0F9D8A),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),

                          // Bottom Row: Status Chip, Payment Chip, and Risk Chip
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              StatusChip.order(order.status.value),
                              StatusChip.payment(order.paymentStatus.value),
                              StatusChip.risk(order.riskLevel),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
