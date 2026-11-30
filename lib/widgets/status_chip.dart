import 'package:flutter/material.dart';

import '../core/constants.dart';

/// Type of chip to display: Order status, Payment status, or Risk assessment level.
enum ChipType { order, payment, risk }

/// A highly readable, color-coded status chip adhering to Roadmap A6 colors:
/// Order: New = Blue, Confirmed = Purple, Packed = Orange, Delivered = Green, Cancelled = Grey.
/// Payment: Unpaid = Red, Partial = Amber, Paid = Green.
/// Risk: Low = Green, Medium = Amber, High = Red.
class StatusChip extends StatefulWidget {
  final String label;
  final ChipType type;
  final IconData? icon;

  const StatusChip({
    super.key,
    required this.label,
    required this.type,
    this.icon,
  });

  factory StatusChip.order(String status) =>
      StatusChip(label: status, type: ChipType.order);

  factory StatusChip.payment(String status) =>
      StatusChip(label: status, type: ChipType.payment);

  factory StatusChip.risk(String level) =>
      StatusChip(label: level, type: ChipType.risk);

  @override
  State<StatusChip> createState() => _StatusChipState();
}

class _StatusChipState extends State<StatusChip> {
  bool _isHovered = false;

  ({Color text, Color bg, Color border}) _resolveColors() {
    final lower = widget.label.trim().toLowerCase();

    switch (widget.type) {
      case ChipType.order:
        switch (lower) {
          case 'new':
            return (
              text: AppConstants.statusNew,
              bg: AppConstants.statusNewBg,
              border: AppConstants.statusNew.withValues(alpha: 0.35),
            );
          case 'confirmed':
            return (
              text: AppConstants.statusConfirmed,
              bg: AppConstants.statusConfirmedBg,
              border: AppConstants.statusConfirmed.withValues(alpha: 0.35),
            );
          case 'packed':
            return (
              text: AppConstants.statusPacked,
              bg: AppConstants.statusPackedBg,
              border: AppConstants.statusPacked.withValues(alpha: 0.35),
            );
          case 'delivered':
            return (
              text: AppConstants.statusDelivered,
              bg: AppConstants.statusDeliveredBg,
              border: AppConstants.statusDelivered.withValues(alpha: 0.35),
            );
          case 'cancelled':
          case 'canceled':
            return (
              text: AppConstants.statusCancelled,
              bg: AppConstants.statusCancelledBg,
              border: AppConstants.statusCancelled.withValues(alpha: 0.35),
            );
          default:
            return (
              text: AppConstants.statusNew,
              bg: AppConstants.statusNewBg,
              border: AppConstants.statusNew.withValues(alpha: 0.35),
            );
        }

      case ChipType.payment:
        switch (lower) {
          case 'unpaid':
            return (
              text: AppConstants.paymentUnpaid,
              bg: AppConstants.paymentUnpaidBg,
              border: AppConstants.paymentUnpaid.withValues(alpha: 0.35),
            );
          case 'partial':
            return (
              text: AppConstants.paymentPartial,
              bg: AppConstants.paymentPartialBg,
              border: AppConstants.paymentPartial.withValues(alpha: 0.35),
            );
          case 'paid':
            return (
              text: AppConstants.paymentPaid,
              bg: AppConstants.paymentPaidBg,
              border: AppConstants.paymentPaid.withValues(alpha: 0.35),
            );
          default:
            return (
              text: AppConstants.paymentUnpaid,
              bg: AppConstants.paymentUnpaidBg,
              border: AppConstants.paymentUnpaid.withValues(alpha: 0.35),
            );
        }

      case ChipType.risk:
        switch (lower) {
          case 'low':
          case 'low risk':
            return (
              text: AppConstants.riskLow,
              bg: AppConstants.riskLowBg,
              border: AppConstants.riskLow.withValues(alpha: 0.35),
            );
          case 'medium':
          case 'medium risk':
            return (
              text: AppConstants.riskMedium,
              bg: AppConstants.riskMediumBg,
              border: AppConstants.riskMedium.withValues(alpha: 0.35),
            );
          case 'high':
          case 'high risk':
            return (
              text: AppConstants.riskHigh,
              bg: AppConstants.riskHighBg,
              border: AppConstants.riskHigh.withValues(alpha: 0.35),
            );
          default:
            return (
              text: AppConstants.riskLow,
              bg: AppConstants.riskLowBg,
              border: AppConstants.riskLow.withValues(alpha: 0.35),
            );
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = _resolveColors();
    final displayText = widget.label.isEmpty
        ? ''
        : '${widget.label[0].toUpperCase()}${widget.label.substring(1)}';

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        decoration: BoxDecoration(
          color: colors.bg,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: _isHovered ? colors.text : colors.border,
            width: _isHovered ? 1.4 : 1.1,
          ),
          boxShadow: _isHovered
              ? [
                  BoxShadow(
                    color: colors.text.withValues(alpha: 0.18),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.icon != null) ...[
              Icon(widget.icon, size: 14, color: colors.text),
              const SizedBox(width: 5),
            ],
            // Vibrant glowing indicator dot
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: colors.text,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: colors.text.withValues(alpha: 0.45),
                    blurRadius: 3,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Text(
              displayText,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: colors.text,
                letterSpacing: 0.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
