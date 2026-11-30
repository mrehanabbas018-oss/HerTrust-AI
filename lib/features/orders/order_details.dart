import '../../core/services/receipt_service.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';

import '../../core/utils/money.dart';
import '../../core/utils/phone.dart';
import '../../core/utils/share.dart';
import '../../widgets/status_chip.dart';
import 'order_model.dart';
import 'advance_message_card.dart';
import 'order_repository.dart';

/// Comprehensive Order Details screen with:
/// - Visual Status Stepper (New -> Confirmed -> Packed -> Delivered)
/// - Single primary Action button (e.g. 'Mark as Confirmed', 'Mark as Packed')
/// - Cancel confirmation dialog (restricted if already delivered)
/// - Line item breakdown with units, sell price, cost, and calculated profit
/// - WhatsApp invoice generation (free wa.me link) & system share
/// - Payment and Delivery safety placeholders (Sections 6 & 9)
class OrderDetailsScreen extends ConsumerStatefulWidget {
  final String orderId;

  const OrderDetailsScreen({super.key, required this.orderId});

  @override
  ConsumerState<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends ConsumerState<OrderDetailsScreen> {
  bool _isUpdating = false;

  Future<void> _advanceStatus(OrderModel order) async {
    final next = order.status.nextStatus;
    if (next == null) return;

    setState(() => _isUpdating = true);
    try {
      final repo = ref.read(orderRepositoryProvider);
      await repo.updateOrderStatus(order.id, next);
      ref.invalidate(orderDetailsProvider(widget.orderId));
      ref.invalidate(ordersListProvider);
      ref.invalidate(allOrdersProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF0F9D8A),
            content: Text('Order status updated to ${next.label}!'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(backgroundColor: Colors.red, content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  Future<void> _confirmCancel(OrderModel order) async {
    if (!order.status.canCancel) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Delivered orders cannot be cancelled.')),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Color(0xFFC62828)),
            SizedBox(width: 8),
            Text('Cancel Order?'),
          ],
        ),
        content: Text(
          'Are you sure you want to cancel Order #${order.id.substring(0, 8)} for ${order.customerName ?? "this customer"}?\n\nThis will record the cancellation reason and adjust the customer risk rating.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep Active'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFC62828),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Yes, Cancel Order',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() => _isUpdating = true);
      try {
        final repo = ref.read(orderRepositoryProvider);
        await repo.updateOrderStatus(order.id, OrderStatus.cancelled);
        ref.invalidate(orderDetailsProvider(widget.orderId));
        ref.invalidate(ordersListProvider);
        ref.invalidate(allOrdersProvider);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Order has been cancelled.')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text('Error: $e')));
        }
      } finally {
        if (mounted) setState(() => _isUpdating = false);
      }
    }
  }

  bool _isSharing = false;
  Future<void> _shareViaWhatsApp(OrderModel order) async {
    if (_isSharing) return;
    _isSharing = true;
    try {
      final message = ReceiptService.generateTextReceipt(
        order: order,
        businessName: 'HerTrust AI',
      );
      await ShareHelper.openWhatsApp(
        phone: order.customerPhone ?? '',
        message: message,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to share this invoice. Please retry.'),
          ),
        );
      }
    } finally {
      _isSharing = false;
    }
  }

  @override
   build(BuildContext context) {
    final orderAsync = ref.watch(orderDetailsProvider(widget.orderId));

    return Scaffold(
      backgroundColor: const Color(0xFFF9F8FC),
      appBar: AppBar(
        title: Text(
          'Order #${widget.orderId.length > 8 ? widget.orderId.substring(0, 8) : widget.orderId}',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: Color(0xFF1A1423),
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF1A1423)),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            tooltip: 'Payments',
            onPressed: () => context.push('/orders/${widget.orderId}/payments'),
            icon: const Icon(Icons.payments_outlined),
          ),
          IconButton(
            tooltip: 'Delivery safety',
            onPressed: () => context.push('/orders/${widget.orderId}/safety'),
            icon: const Icon(Icons.shield_outlined),
          ),
          IconButton(
            tooltip: 'Reminders',
            onPressed: () =>
                context.push('/orders/${widget.orderId}/reminders'),
            icon: const Icon(Icons.notifications_outlined),
          ),
          orderAsync.when(
            data: (order) => order != null
                ? IconButton(
                    tooltip: 'Share via WhatsApp',
                    icon: const Icon(
                      Icons.share_rounded,
                      color: AppConstants.primaryPurple,
                    ),
                    onPressed: () => _shareViaWhatsApp(order),
                  )
                : const SizedBox.shrink(),
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: const Color(0xFFECE7F3), height: 1),
        ),
      ),
      body: orderAsync.when(
        data: (order) {
          if (order == null) {
            return const Center(child: Text('Order not found.'));
          }
          return _buildOrderContent(order);
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppConstants.primaryPurple),
        ),
        error: (err, _) => Center(child: Text('Error loading order: $err')),
      ),
    );
  }

   SingleChildScrollView _buildOrderContent(OrderModel order) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Status Stepper Card
          _buildStatusStepper(order),
          const SizedBox(height: 16),

          // 2. Primary Status Transition Action Button & Cancel Option
          _buildActionButtons(order),
          const SizedBox(height: 16),

          // 3. Customer Info & Quick Contact
          _buildCustomerSummaryCard(order),
          const SizedBox(height: 16),

          // 4. Line Items Table
          _buildLineItemsCard(order),
          const SizedBox(height: 16),

          // 5. Financial Summary & True Profit Breakdown
          _buildFinancialSummaryCard(order),
          const SizedBox(height: 16),

          // 6. Section 6: Payment Details & Advance Status
          _buildPaymentSection(order),
          const SizedBox(height: 16),

          if (order.advanceAmount == 0 &&
              order.balanceDue > 0 &&
              order.status != OrderStatus.cancelled)
            AdvanceMessageCard(
              customerName: order.customerName ?? 'Customer',
              customerPhone: order.customerPhone,
              orderId: order.id,
              orderTotal: order.balanceDue,
              initialRecommendedAdvance:
                  (order.balanceDue * (order.riskLevel == 'high' ? 0.5 : 0.3))
                      .round(),
            ),
          // 7. Section 9: Delivery Safety & Location Risk
          _buildDeliverySafetySection(order),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Status Stepper
  // ---------------------------------------------------------------------------

   Widget _buildStatusStepper(OrderModel order) {
    final stages = [
      (OrderStatus.newOrder, 'New', Icons.fiber_new_rounded),
      (OrderStatus.confirmed, 'Confirmed', Icons.thumb_up_alt_rounded),
      (OrderStatus.packed, 'Packed', Icons.inventory_2_rounded),
      (OrderStatus.delivered, 'Delivered', Icons.task_alt_rounded),
    ];

    final isCancelled = order.status == OrderStatus.cancelled;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Order Progression',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: Color(0xFF665E73),
                ),
              ),
              StatusChip.order(order.status.value),
            ],
          ),
          const SizedBox(height: 16),

          if (isCancelled)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF2F2F2),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade400),
              ),
              child: const Row(
                children: [
                  Icon(Icons.cancel_rounded, color: Colors.grey),
                  SizedBox(width: 8),
                  Text(
                    'This order was cancelled.',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ],
              ),
            )
          else
            Row(
              children: List.generate(stages.length * 2 - 1, (index) {
                if (index.isOdd) {
                  // Connecting line
                  final stageIndex = index ~/ 2;
                  final currentStageIdx = stages.indexWhere(
                    (s) => s.$1 == order.status,
                  );
                  final isPassed = stageIndex < currentStageIdx;

                  return Expanded(
                    child: Container(
                      height: 3,
                      color: isPassed
                          ? AppConstants.primaryPurple
                          : const Color(0xFFE2DCEB),
                    ),
                  );
                } else {
                  // Step node
                  final stageIndex = index ~/ 2;
                  final stage = stages[stageIndex];
                  final currentStageIdx = stages.indexWhere(
                    (s) => s.$1 == order.status,
                  );
                  final isCurrent = stage.$1 == order.status;
                  final isDone = stageIndex <= currentStageIdx;

                  return Column(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isCurrent
                              ? AppConstants.primaryPurple
                              : isDone
                              ? AppConstants.accentTeal
                              : const Color(0xFFF3ECFA),
                          border: Border.all(
                            color: isCurrent || isDone
                                ? Colors.transparent
                                : const Color(0xFFE2DCEB),
                          ),
                        ),
                        child: Icon(
                          stage.$3,
                          size: 16,
                          color: isCurrent || isDone
                              ? Colors.white
                              : const Color(0xFF888194),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        stage.$2,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: isCurrent
                              ? FontWeight.bold
                              : FontWeight.normal,
                          color: isCurrent
                              ? AppConstants.primaryPurple
                              : const Color(0xFF665E73),
                        ),
                      ),
                    ],
                  );
                }
              }),
            ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Action Buttons
  // ---------------------------------------------------------------------------

   RenderObjectWidget _buildActionButtons(OrderModel order) {
    if (order.status == OrderStatus.delivered ||
        order.status == OrderStatus.cancelled) {
      return const SizedBox.shrink();
    }

    final nextLabel = order.status.nextActionLabel;

    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _isUpdating ? null : () => _advanceStatus(order),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppConstants.primaryPurple,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 2,
            ),
            child: _isUpdating
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.arrow_forward_rounded, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        nextLabel,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
        if (order.status.canCancel) ...[
          const SizedBox(height: 6),
          TextButton(
            onPressed: _isUpdating ? null : () => _confirmCancel(order),
            child: const Text(
              'Cancel Order',
              style: TextStyle(
                color: Color(0xFFC62828),
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Customer Card
  // ---------------------------------------------------------------------------

   Widget _buildCustomerSummaryCard(OrderModel order) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2DCEB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                order.customerName ?? 'Customer',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: Color(0xFF1A1423),
                ),
              ),
              StatusChip.risk(order.riskLevel),
            ],
          ),
          const SizedBox(height: 6),
          if (order.customerPhone != null && order.customerPhone!.isNotEmpty)
            Row(
              children: [
                const Icon(
                  Icons.phone_rounded,
                  size: 14,
                  color: Color(0xFF665E73),
                ),
                const SizedBox(width: 6),
                Text(
                  PhoneHelper.display(order.customerPhone!),
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF665E73),
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'WhatsApp Message',
                  icon: const Icon(
                    Icons.chat_bubble_rounded,
                    size: 18,
                    color: Color(0xFF0F9D8A),
                  ),
                  onPressed: () => _shareViaWhatsApp(order),
                ),
                IconButton(
                  tooltip: 'Direct Call',
                  icon: const Icon(
                    Icons.phone_in_talk_rounded,
                    size: 18,
                    color: AppConstants.primaryPurple,
                  ),
                  onPressed: () =>
                      ShareHelper.makePhoneCall(order.customerPhone!),
                ),
              ],
            ),
          if (order.deliveryAddress != null &&
              order.deliveryAddress!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.location_on_rounded,
                  size: 14,
                  color: Color(0xFF665E73),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    order.deliveryAddress!,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFF665E73),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Line Items Card
  // ---------------------------------------------------------------------------

   Widget _buildLineItemsCard(OrderModel order) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2DCEB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Items Ordered',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              Text(
                '${order.items.length} Product${order.items.length == 1 ? "" : "s"}',
                style: const TextStyle(fontSize: 12, color: Color(0xFF665E73)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: order.items.length,
            separatorBuilder: (_, _) => const Divider(color: Color(0xFFECE7F3)),
            itemBuilder: (context, index) {
              final item = order.items[index];
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.productName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        '${formatRs(item.unitPrice)} × ${item.quantity}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFF665E73),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    formatRs(item.lineTotal),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13.5,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Financial Summary & True Profit Formula Breakdown
  // ---------------------------------------------------------------------------

Widget _buildFinancialSummaryCard(OrderModel order) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2DCEB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Financial & Profit Breakdown',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(height: 12),
          _summaryRow('Items Subtotal', formatRs(order.itemsSubtotal)),
          _summaryRow('Delivery Fee', formatRs(order.deliveryCost)),
          if (order.otherCost > 0)
            _summaryRow('Packaging / Other Cost', formatRs(order.otherCost)),
          const Divider(color: Color(0xFFECE7F3), height: 18),
          _summaryRow(
            'Total Order Amount',
            formatRs(order.total),
            isBold: true,
            textColor: const Color(0xFF1A1423),
          ),
          if (order.advanceAmount > 0) ...[
            _summaryRow(
              'Total Paid',
              '- ${formatRs(order.advanceAmount)}',
              textColor: const Color(0xFF0F9D8A),
            ),
            _summaryRow(
              'Balance (COD) Due',
              formatRs(order.balanceDue),
              isBold: true,
              textColor: const Color(0xFFE65100),
            ),
          ],
          const SizedBox(height: 12),

          // User formula: profit = sum(quantity * (unit_price - unit_cost)) - other_cost - delivery_cost
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFE6F7F5),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFF0F9D8A).withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Calculated Net Profit',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: Color(0xFF0F9D8A),
                      ),
                    ),
                    Text(
                      'formula: (sell - cost) - packaging - delivery',
                      style: TextStyle(fontSize: 10, color: Color(0xFF0F9D8A)),
                    ),
                  ],
                ),
                Text(
                  formatRs(order.profit),
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 17,
                    color: Color(0xFF0B7466),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

   Padding _summaryRow(
    String label,
    String value, {
    bool isBold = false,
    Color? textColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              color: const Color(0xFF665E73),
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
              color: textColor ?? const Color(0xFF1A1423),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Payment Section (Section 6 Placeholder)
  // ---------------------------------------------------------------------------

   Container _buildPaymentSection(OrderModel order) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2DCEB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.payment_rounded,
                    size: 16,
                    color: AppConstants.primaryPurple,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Payment Verification',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13.5,
                    ),
                  ),
                ],
              ),
              StatusChip.payment(order.paymentStatus.value),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            order.paymentStatus == PaymentStatus.paid
                ? 'Payment fully settled in advance.'
                : order.paymentStatus == PaymentStatus.partial
                ? 'Rs. ${order.advanceAmount} advance recorded. Collect Rs. ${order.balanceDue} via COD upon delivery.'
                : 'Unpaid order. Rider must collect full amount (Rs. ${order.total}) in cash.',
            style: const TextStyle(fontSize: 12, color: Color(0xFF665E73)),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Delivery Safety Section (Section 9 Placeholder)
  // ---------------------------------------------------------------------------

   Container _buildDeliverySafetySection(OrderModel order) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2DCEB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.shield_outlined,
                    size: 16,
                    color: AppConstants.accentTeal,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Delivery Safety Shield',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13.5,
                    ),
                  ),
                ],
              ),
              Text(
                'Risk Score: ${order.riskScore}/100',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                  color: Color(0xFF665E73),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: order.riskReasons.map((reason) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '• ',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppConstants.primaryPurple,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        reason,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF665E73),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
