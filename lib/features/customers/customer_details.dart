import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/money.dart';
import '../../core/utils/phone.dart';
import '../../core/utils/share.dart';
import '../../widgets/status_chip.dart';
import 'customer_form.dart';

import 'customer_model.dart';
import 'customer_repository.dart';

/// Customer Details Bottom Sheet / Screen.
///
/// Features:
/// - Customer Contact Card: Formatted phone, quick copy, and delivery address.
/// - Trust Score breakdown: Score (0–100), trust tier, and risk explanation.
/// - Quick Action Bar: Direct Phone Call, WhatsApp chat launcher (wa.me), and Add Order.
/// - Order History: Live list of recent orders with status chips and whole Rupee totals.
/// - Archive / Restore: Replaces hard delete because the database enforces `ON DELETE RESTRICT`
///   on `orders.customer_id`. Archiving preserves business history while hiding from suggestions.
class CustomerDetailsSheet extends ConsumerStatefulWidget {
  final CustomerModel customer;

  const CustomerDetailsSheet({super.key, required this.customer});

  @override
  ConsumerState<CustomerDetailsSheet> createState() =>
      _CustomerDetailsSheetState();
}

class _CustomerDetailsSheetState extends ConsumerState<CustomerDetailsSheet> {
  late CustomerModel _customer;
  List<Map<String, dynamic>> _recentOrders = [];
  bool _loadingOrders = true;

  @override
  void initState() {
    super.initState();
    _customer = widget.customer;
    _fetchRecentOrders();
  }

  Future<void> _fetchRecentOrders() async {
    final repo = ref.read(customerRepositoryProvider);
    try {
      final orders = await repo.recentOrders(_customer.id);
      if (mounted) {
        setState(() {
          _recentOrders = orders;
          _loadingOrders = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loadingOrders = false);
      }
    }
  }

  void _copyPhone() {
    Clipboard.setData(ClipboardData(text: _customer.phone));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Copied ${PhoneHelper.display(_customer.phone)} to clipboard',
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _makePhoneCall() {
    ShareHelper.makePhoneCall(_customer.phone);
  }

  void _openWhatsApp() {
    ShareHelper.openWhatsApp(
      phone: _customer.phone,
      message:
          'Assalam o Alaikum ${_customer.name}, this is from HerTrust AI store regarding your order.',
    );
  }

  void _editCustomer() async {
    final updated = await Navigator.of(context).push<CustomerModel>(
      MaterialPageRoute(builder: (_) => CustomerForm(customer: _customer)),
    );
    if (updated != null && mounted) {
      setState(() => _customer = updated);
    }
  }

  void _toggleArchive() async {
    final isBlocked = _customer.blocked;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(isBlocked ? 'Restore Customer?' : 'Archive Customer?'),
        content: Text(
          isBlocked
              ? 'This customer will appear as active in your Customer Book and order suggestions.'
              : 'Customers with past orders cannot be permanently deleted. Archiving hides them from new order suggestions while keeping all order history safe.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: isBlocked
                  ? AppConstants.primaryPurple
                  : AppConstants.paymentUnpaid,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(isBlocked ? 'Restore' : 'Archive'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      final repo = ref.read(customerRepositoryProvider);
      if (isBlocked) {
        await repo.unarchive(_customer.id);
        setState(() => _customer = _customer.copyWith(blocked: false));
      } else {
        await repo.archive(_customer.id);
        setState(() => _customer = _customer.copyWith(blocked: true));
      }
      if (mounted) {
        Navigator.of(context).pop(true); // notify list to refresh
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final initials = _customer.name.trim().isNotEmpty
        ? _customer.name
              .trim()
              .split(' ')
              .map((w) => w[0])
              .take(2)
              .join()
              .toUpperCase()
        : '?';

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Drag Handle ───────────────────────────────────────────────────
          const SizedBox(height: 10),
          Center(
            child: Container(
              width: 44,
              height: 4.5,
              decoration: BoxDecoration(
                color: AppConstants.borderSubtle,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // ── Scrollable Body ───────────────────────────────────────────────
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.spacingMd,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Header Profile Row
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          gradient: AppConstants.primaryGradient,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppConstants.primaryPurple.withValues(
                                alpha: 0.3,
                              ),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            initials,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _customer.name,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: AppConstants.textDark,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 2),
                            GestureDetector(
                              onTap: _copyPhone,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    PhoneHelper.display(_customer.phone),
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: AppConstants.primaryPurple,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  const Icon(
                                    Icons.copy_rounded,
                                    size: 14,
                                    color: AppConstants.textMuted,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Edit Button
                      IconButton(
                        icon: const Icon(
                          Icons.edit_outlined,
                          color: AppConstants.primaryPurple,
                        ),
                        tooltip: 'Edit Customer',
                        onPressed: _editCustomer,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // 2. Action Hub: Call, WhatsApp, Add Order
                  Row(
                    children: [
                      // Call button
                      Expanded(
                        child: _ActionTile(
                          icon: Icons.phone_in_talk_rounded,
                          label: 'Call',
                          color: AppConstants.primaryPurple,
                          bgColor: AppConstants.primaryPurpleTint,
                          onTap: _makePhoneCall,
                        ),
                      ),
                      const SizedBox(width: 10),
                      // WhatsApp button
                      Expanded(
                        child: _ActionTile(
                          icon: Icons.chat_rounded,
                          label: 'WhatsApp',
                          color: const Color(0xFF2E7D32),
                          bgColor: const Color(0xFFE8F5E9),
                          onTap: _openWhatsApp,
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Add Order button
                      Expanded(
                        child: _ActionTile(
                          icon: Icons.add_shopping_cart_rounded,
                          label: 'Add Order',
                          color: AppConstants.accentTealDark,
                          bgColor: AppConstants.accentTealTint,
                          onTap: () {
                            Navigator.of(context).pop();
                            context.go('/orders');
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Creating order for ${_customer.name}',
                                ),
                                backgroundColor: AppConstants.primaryPurple,
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // 3. Trust Score & Verification Card
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppConstants.surfaceLight,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppConstants.borderSubtle),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.shield_rounded,
                                  size: 18,
                                  color: AppConstants.primaryPurple,
                                ),
                                const SizedBox(width: 6),
                                const Text(
                                  'Trust Score',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: AppConstants.textDark,
                                  ),
                                ),
                              ],
                            ),
                            Chip(
                              label: Text('Trust: ${_customer.trustScore}/100'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        // Score bar
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: _customer.trustScore / 100.0,
                            minHeight: 8,
                            backgroundColor: AppConstants.dividerColor,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              _customer.trustLevel == TrustLevel.low
                                  ? AppConstants.statusDelivered
                                  : (_customer.trustLevel == TrustLevel.medium
                                        ? AppConstants.statusPacked
                                        : AppConstants.paymentUnpaid),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _getTrustExplanation(_customer.trustLevel),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppConstants.textMuted,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 4. Contact & Address Info
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppConstants.borderSubtle),
                    ),
                    child: Column(
                      children: [
                        _InfoRow(
                          icon: Icons.location_on_outlined,
                          label: 'Delivery Address',
                          value: _customer.address?.isNotEmpty == true
                              ? _customer.address!
                              : 'No address added yet',
                          isMuted: _customer.address?.isNotEmpty != true,
                        ),
                        const Divider(height: 20),
                        _InfoRow(
                          icon: Icons.calendar_today_rounded,
                          label: 'Customer Since',
                          value: formatDate(_customer.createdAt),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // 5. Order History
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Order History',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppConstants.textDark,
                        ),
                      ),
                      Text(
                        '${_recentOrders.length} order(s)',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppConstants.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  if (_loadingOrders)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  else if (_recentOrders.isEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 24,
                        horizontal: 16,
                      ),
                      decoration: BoxDecoration(
                        color: AppConstants.surfaceLight,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppConstants.borderSubtle),
                      ),
                      child: Center(
                        child: Column(
                          children: const [
                            Icon(
                              Icons.receipt_long_outlined,
                              color: AppConstants.textSecondary,
                              size: 36,
                            ),
                            SizedBox(height: 8),
                            Text(
                              'No orders placed yet',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: AppConstants.textDark,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Tap "Add Order" above to record their first order.',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppConstants.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _recentOrders.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (ctx, i) {
                        final order = _recentOrders[i];
                        final total = (order['total'] as num?)?.toInt() ?? 0;
                        final statusStr = order['status'] as String? ?? 'new';
                        final dateStr = order['created_at'] as String?;
                        final parsedDate = dateStr != null
                            ? DateTime.tryParse(dateStr)
                            : null;

                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppConstants.borderSubtle,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppConstants.primaryPurpleTint,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.receipt_rounded,
                                  size: 18,
                                  color: AppConstants.primaryPurple,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      formatRs(total),
                                      style: const TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w800,
                                        color: AppConstants.textDark,
                                      ),
                                    ),
                                    Text(
                                      parsedDate != null
                                          ? formatDate(parsedDate)
                                          : 'Recent',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AppConstants.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              StatusChip(
                                label:
                                    statusStr[0].toUpperCase() +
                                    statusStr.substring(1),
                                type: ChipType.order,
                              ),
                            ],
                          ),
                        );
                      },
                    ),

                  const SizedBox(height: 24),

                  // 6. Archive / Block Button
                  Center(
                    child: TextButton.icon(
                      icon: Icon(
                        _customer.blocked
                            ? Icons.unarchive_outlined
                            : Icons.archive_outlined,
                        color: _customer.blocked
                            ? AppConstants.primaryPurple
                            : AppConstants.textMuted,
                        size: 18,
                      ),
                      label: Text(
                        _customer.blocked
                            ? 'Restore Customer'
                            : 'Archive Customer',
                        style: TextStyle(
                          color: _customer.blocked
                              ? AppConstants.primaryPurple
                              : AppConstants.textMuted,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onPressed: _toggleArchive,
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getTrustExplanation(TrustLevel level) {
    switch (level) {
      case TrustLevel.low:
        return 'Low Risk: Customer has high reliability and completed deliveries.';
      case TrustLevel.medium:
        return 'Moderate: Default trust score for new customers. Advance payment is recommended for large orders.';
      case TrustLevel.high:
        return 'High Risk: History of cancellations or pending payments. Full advance payment advised.';
    }
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color bgColor;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.bgColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isMuted;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.isMuted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppConstants.textMuted),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppConstants.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isMuted
                      ? AppConstants.textMuted
                      : AppConstants.textDark,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
