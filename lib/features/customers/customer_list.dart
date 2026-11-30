import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_colors.dart';
import '../../widgets/hertrust_ui.dart';
import '../../core/utils/phone.dart';
import 'customer_model.dart';
import 'customer_repository.dart';

/// Professional Customer Directory screen with glowing gradient borders,
/// interactive hover transitions, instant search, trust score segmentation,
/// and one-tap WhatsApp/Call actions.
class CustomerListScreen extends StatefulWidget {
  const CustomerListScreen({super.key});

  @override
  State<CustomerListScreen> createState() => _CustomerListScreenState();
}

class _CustomerListScreenState extends State<CustomerListScreen>
    with SingleTickerProviderStateMixin {
  final CustomerRepository _repository = CustomerRepository();
  final TextEditingController _searchController = TextEditingController();

  List<CustomerModel> _allCustomers = [];
  List<CustomerModel> _filteredCustomers = [];
  bool _isLoading = true;
  bool _loadFailed = false;
  String _activeFilter = 'all'; // 'all', 'high', 'orders', 'risk'

  late AnimationController _borderAnimController;

  @override
  void initState() {
    super.initState();
    _borderAnimController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
    _loadCustomers();
  }

  @override
  void dispose() {
    _borderAnimController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCustomers() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _loadFailed = false;
    });
    try {
      final list = await _repository.fetchCustomers();
      if (!mounted) return;
      setState(() {
        _allCustomers = list;
        _applyFilters();
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadFailed = true;
      });
    }
  }

  void _applyFilters() {
    final query = _searchController.text.trim().toLowerCase();
    setState(() {
      _filteredCustomers = _allCustomers.where((c) {
        // Query filter
        final matchesQuery =
            query.isEmpty ||
            c.name.toLowerCase().contains(query) ||
            c.phone.contains(query) ||
            (c.address != null && c.address!.toLowerCase().contains(query));

        if (!matchesQuery) return false;

        // Segment filter
        switch (_activeFilter) {
          case 'high':
            return c.trustScore >= 70;
          case 'orders':
            return c.orderCount > 0;
          case 'risk':
            return c.trustScore < 40;
          case 'all':
          default:
            return true;
        }
      }).toList();
    });
  }

  Future<void> _openWhatsApp(String phone, String name) async {
    final cleanPhone = PhoneHelper.toWhatsApp(phone);
    final msg = Uri.encodeComponent(
      'Salam $name! Thank you for choosing us. How can I help you today?',
    );
    final uri = Uri.parse('https://wa.me/$cleanPhone?text=$msg');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _openDialer(String phone) async {
    final uri = Uri.parse('tel:$phone');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalCustomers = _allCustomers.length;
    final highTrustCount = _allCustomers
        .where((c) => c.trustScore >= 70)
        .length;
    final activeOrdersCount = _allCustomers
        .where((c) => c.orderCount > 0)
        .length;
    final atRiskCount = _allCustomers.where((c) => c.trustScore < 40).length;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.people_alt_rounded,
                color: AppColors.primary,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Customer Directory',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  '$totalCustomers Verified Contacts',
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
          IconButton(
            tooltip: 'Product Catalog (Section 3)',
            icon: const Icon(
              Icons.inventory_2_outlined,
              color: AppColors.primary,
            ),
            onPressed: () => context.push('/products'),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: ElevatedButton.icon(
              onPressed: () async {
                final created = await context.push('/customers/new');
                if (created == true) _loadCustomers();
              },
              icon: const Icon(Icons.person_add_rounded, size: 18),
              label: const Text(
                'Add Customer',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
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
          child: Container(color: const Color(0xFFE2E8F0), height: 1),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _loadCustomers,
        color: AppColors.primary,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 4-Card Executive KPI Summary Bar
              _buildMetricsSummary(
                totalCustomers: totalCustomers,
                highTrustCount: highTrustCount,
                activeOrdersCount: activeOrdersCount,
                atRiskCount: atRiskCount,
              ),
              const SizedBox(height: 20),

              // Search & Filter Box with animated border aura
              _buildSearchAndFilters(),
              const SizedBox(height: 20),

              // Customer Directory List
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 80),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primary,
                      strokeWidth: 3,
                    ),
                  ),
                )
              else if (_loadFailed)
                TextButton(
                  onPressed: _loadCustomers,
                  child: const Text(
                    'Cloud customers unavailable. Check connection/database setup, then retry.',
                  ),
                )
              else if (_filteredCustomers.isEmpty)
                _buildEmptyState()
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _filteredCustomers.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final customer = _filteredCustomers[index];
                    return _CustomerCard(
                      customer: customer,
                      onTap: () async {
                        await context.push('/customers/${customer.id}');
                        _loadCustomers();
                      },
                      onWhatsApp: () =>
                          _openWhatsApp(customer.phone, customer.name),
                      onCall: () => _openDialer(customer.phone),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetricsSummary({
    required int totalCustomers,
    required int highTrustCount,
    required int activeOrdersCount,
    required int atRiskCount,
  }) {
    return LayoutBuilder(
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
              label: 'TOTAL BUYERS',
              value: '$totalCustomers',
              color: const Color(0xFF4F46E5),
              badge: '100%',
              icon: Icons.people_outline_rounded,
            ),
            KpiStatTile(
              label: 'TRUSTED (70+)',
              value: '$highTrustCount',
              color: const Color(0xFF0D9488),
              badge: totalCustomers > 0
                  ? '${((highTrustCount / totalCustomers) * 100).toStringAsFixed(0)}%'
                  : '0%',
              icon: Icons.verified_user_outlined,
            ),
            KpiStatTile(
              label: 'WITH ORDERS',
              value: '$activeOrdersCount',
              color: const Color(0xFFD97706),
              badge: 'Active',
              icon: Icons.shopping_bag_outlined,
            ),
            KpiStatTile(
              label: 'AT RISK (<40)',
              value: '$atRiskCount',
              color: const Color(0xFFDC2626),
              badge: 'Review',
              icon: Icons.warning_amber_rounded,
            ),
          ],
        );
      },
    );
  }

  

  Widget _buildSearchAndFilters() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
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
          // Search Input with glowing border on focus
          TextField(
            controller: _searchController,
            onChanged: (_) => _applyFilters(),
            style: const TextStyle(fontSize: 14, color: Color(0xFF0F172A)),
            decoration: InputDecoration(
              hintText: 'Search by customer name, phone number, or city...',
              hintStyle: const TextStyle(
                color: Color(0xFF94A3B8),
                fontSize: 13.5,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: Color(0xFF64748B),
                size: 20,
              ),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        _applyFilters();
                      },
                    )
                  : null,
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 2,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Segmentation Filter Pills
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildFilterChip('all', 'All Buyers (${_allCustomers.length})'),
              _buildFilterChip(
                'high',
                '⭐ High Trust (70+)',
                accentColor: const Color(0xFF0D9488),
              ),
              _buildFilterChip(
                'orders',
                '📦 Has Orders',
                accentColor: const Color(0xFFD97706),
              ),
              _buildFilterChip(
                'risk',
                '⚠️ At Risk (<40)',
                accentColor: const Color(0xFFDC2626),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(
    String filterKey,
    String label, {
    Color? accentColor,
  }) {
    final isSelected = _activeFilter == filterKey;
    final color = accentColor ?? AppColors.primary;

    return InkWell(
      onTap: () {
        setState(() {
          _activeFilter = filterKey;
          _applyFilters();
        });
      },
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? color : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? color : const Color(0xFFE2E8F0),
            width: isSelected ? 1.5 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.25),
                    blurRadius: 8,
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

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(48),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.person_search_rounded,
              color: AppColors.primary,
              size: 48,
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'No customers found',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Add your first customer to track order history, COD risk, and verified deliveries.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 22),
          ElevatedButton.icon(
            onPressed: () async {
              final created = await context.push('/customers/new');
              if (created == true) _loadCustomers();
            },
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Add First Customer'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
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

/// Highly styled Customer Card featuring:
/// - 4px left accent border colored by Trust Score tier
/// - Glowing avatar ring with subtle pulse
/// - Quick action WhatsApp & Phone dialer buttons
/// - Hover elevation animation
class _CustomerCard extends StatefulWidget {
  final CustomerModel customer;
  final VoidCallback onTap;
  final VoidCallback onWhatsApp;
  final VoidCallback onCall;

  const _CustomerCard({
    required this.customer,
    required this.onTap,
    required this.onWhatsApp,
    required this.onCall,
  });

  @override
  State<_CustomerCard> createState() => _CustomerCardState();
}

class _CustomerCardState extends State<_CustomerCard> {
  bool _isHovered = false;

  Color get _tierColor {
    final score = widget.customer.trustScore;
    if (score >= 70) return const Color(0xFF0D9488); // Teal Green
    if (score >= 40) return const Color(0xFFD97706); // Warm Amber
    return const Color(0xFFDC2626); // Alert Red
  }

  String get _tierName {
    final score = widget.customer.trustScore;
    if (score >= 70) return 'High Trust';
    if (score >= 40) return 'Medium Trust';
    return 'High Risk';
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.customer;
    final formattedPhone = PhoneHelper.display(c.phone);

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, _isHovered ? -2 : 0, 0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _isHovered
                ? _tierColor.withValues(alpha: 0.4)
                : const Color(0xFFE2E8F0),
            width: _isHovered ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: _isHovered
                  ? _tierColor.withValues(alpha: 0.08)
                  : Colors.black.withValues(alpha: 0.02),
              blurRadius: _isHovered ? 14 : 6,
              offset: Offset(0, _isHovered ? 6 : 2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(13),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Animated Left Accent Indicator
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: _isHovered ? 6 : 4,
                  color: _tierColor,
                ),

                // Card Content Area
                Expanded(
                  child: InkWell(
                    onTap: widget.onTap,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      child: Row(
                        children: [
                          // Avatar with animated colored ring
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: _tierColor.withValues(alpha: 0.4),
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: _tierColor.withValues(alpha: 0.15),
                                  blurRadius: 6,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                            child: CircleAvatar(
                              backgroundColor: _tierColor.withValues(
                                alpha: 0.12,
                              ),
                              child: Text(
                                c.name.isNotEmpty
                                    ? c.name.substring(0, 1).toUpperCase()
                                    : '?',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 18,
                                  color: _tierColor,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),

                          // Customer Meta
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        c.name,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF0F172A),
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    // Trust Badge
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _tierColor.withValues(
                                          alpha: 0.12,
                                        ),
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                          color: _tierColor.withValues(
                                            alpha: 0.3,
                                          ),
                                          width: 0.8,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.shield_rounded,
                                            size: 11,
                                            color: _tierColor,
                                          ),
                                          const SizedBox(width: 3),
                                          Text(
                                            '${c.trustScore}% · $_tierName',
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w700,
                                              color: _tierColor,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.phone_rounded,
                                      size: 13,
                                      color: Color(0xFF94A3B8),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      formattedPhone,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: Color(0xFF475569),
                                      ),
                                    ),
                                    if (c.address != null &&
                                        c.address!.isNotEmpty) ...[
                                      const SizedBox(width: 8),
                                      const Text(
                                        '•',
                                        style: TextStyle(
                                          color: Color(0xFFCBD5E1),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      const Icon(
                                        Icons.location_on_rounded,
                                        size: 13,
                                        color: Color(0xFF94A3B8),
                                      ),
                                      const SizedBox(width: 3),
                                      Flexible(
                                        child: Text(
                                          c.address!,
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            color: Color(0xFF64748B),
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 1.5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF1F5F9),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        '${c.orderCount} ${c.orderCount == 1 ? "Order" : "Orders"}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF475569),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '${c.orderCount} order${c.orderCount == 1 ? "" : "s"} placed',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF059669),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          // Quick Action Buttons (Call + WhatsApp)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton.filledTonal(
                                tooltip: 'Direct Call',
                                onPressed: widget.onCall,
                                icon: const Icon(
                                  Icons.phone_in_talk_rounded,
                                  size: 16,
                                ),
                                style: IconButton.styleFrom(
                                  backgroundColor: const Color(0xFFEFF6FF),
                                  foregroundColor: const Color(0xFF2563EB),
                                  padding: const EdgeInsets.all(8),
                                ),
                              ),
                              const SizedBox(width: 6),
                              IconButton.filledTonal(
                                tooltip: 'WhatsApp Message',
                                onPressed: widget.onWhatsApp,
                                icon: const Icon(
                                  Icons.chat_bubble_rounded,
                                  size: 16,
                                ),
                                style: IconButton.styleFrom(
                                  backgroundColor: const Color(0xFFECFDF5),
                                  foregroundColor: const Color(0xFF059669),
                                  padding: const EdgeInsets.all(8),
                                ),
                              ),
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
