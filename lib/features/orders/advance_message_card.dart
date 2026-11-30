import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants.dart';
import '../../core/utils/money.dart';
import '../../core/utils/share.dart';
import 'risk_service.dart';

/// Advance Payment Request Card for Section 5 (Risk and Trust).
///
/// Features:
/// - Formats culturally respectful bilingual message (English + Roman Urdu).
/// - Copy button with Clipboard integration and feedback SnackBar.
/// - One-tap WhatsApp share button targeting customer's phone number.
/// - Adjustable advance amount picker.
class AdvanceMessageCard extends StatefulWidget {
  final String customerName;
  final String? customerPhone;
  final String? orderId;
  final int orderTotal;
  final int initialRecommendedAdvance;
  final String sellerName;
  final String? accountDetails;

  const AdvanceMessageCard({
    super.key,
    required this.customerName,
    this.customerPhone,
    this.orderId,
    required this.orderTotal,
    required this.initialRecommendedAdvance,
    this.sellerName = 'HerTrust Seller',
    this.accountDetails,
  });

  @override
  State<AdvanceMessageCard> createState() => _AdvanceMessageCardState();
}

class _AdvanceMessageCardState extends State<AdvanceMessageCard> {
  late int _advanceAmount;
  final TextEditingController _messageController = TextEditingController();
  bool _isCopied = false;

  @override
  void initState() {
    super.initState();
    _advanceAmount = widget.initialRecommendedAdvance > 0
        ? widget.initialRecommendedAdvance
        : (widget.orderTotal * 0.3).round();

    _regenerateMessage();
  }

  void _regenerateMessage() {
    final generated = RiskService.generateAdvanceMessage(
      customerName: widget.customerName,
      sellerName: widget.sellerName,
      orderTotal: widget.orderTotal,
      recommendedAdvance: _advanceAmount,
      orderId: widget.orderId,
      accountDetails: widget.accountDetails,
    );
    _messageController.text = generated;
  }

  @override
  void didUpdateWidget(covariant AdvanceMessageCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.orderTotal != widget.orderTotal ||
        oldWidget.initialRecommendedAdvance !=
            widget.initialRecommendedAdvance) {
      _advanceAmount = widget.initialRecommendedAdvance > 0
          ? widget.initialRecommendedAdvance
          : (widget.orderTotal * 0.3).round();
      _regenerateMessage();
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _copyMessage() async {
    await Clipboard.setData(ClipboardData(text: _messageController.text));
    if (!mounted) return;
    setState(() => _isCopied = true);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
              SizedBox(width: 8),
              Text(
                'Advance request message copied to clipboard!',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          backgroundColor: AppConstants.primaryPurple,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }

    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) setState(() => _isCopied = false);
    });
  }

  Future<void> _sendViaWhatsApp() async {
    final phone = widget.customerPhone;
    if (phone == null || phone.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Customer phone number is required to send via WhatsApp.',
          ),
          backgroundColor: AppConstants.paymentUnpaid,
        ),
      );
      return;
    }

    await ShareHelper.openWhatsApp(
      phone: phone,
      message: _messageController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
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
          // Header Bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.mark_chat_unread_rounded,
                    size: 18,
                    color: Color(0xFF25D366),
                  ),
                  SizedBox(width: 8),
                  Text(
                    'WhatsApp Advance Request',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppConstants.textDark,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Section 5 Shield',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2E7D32),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Advance Amount Selection
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF9F8FC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFECE7F3)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Recommended Advance',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppConstants.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      MoneyUtils.formatRs(_advanceAmount),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F9D8A),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    _buildQuickPercentageButton('30%', 0.3),
                    const SizedBox(width: 6),
                    _buildQuickPercentageButton('50%', 0.5),
                    const SizedBox(width: 6),
                    _buildQuickPercentageButton('Full', 1.0),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Message Preview Container
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFAF9FD),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2DCEB)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Message Preview (Bilingual)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    Text(
                      widget.customerPhone != null &&
                              widget.customerPhone!.isNotEmpty
                          ? 'To: ${widget.customerPhone}'
                          : 'No phone provided',
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AppConstants.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  _messageController.text,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF1E293B),
                    height: 1.45,
                  ),
                  maxLines: 8,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Action Buttons: Copy and WhatsApp
          Row(
            children: [
              // Copy Button
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _copyMessage,
                  icon: Icon(
                    _isCopied ? Icons.check_rounded : Icons.copy_rounded,
                    size: 16,
                  ),
                  label: Text(
                    _isCopied ? 'Copied!' : 'Copy Message',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppConstants.primaryPurple,
                    side: const BorderSide(color: AppConstants.primaryPurple),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 10),

              // WhatsApp Share Button
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _sendViaWhatsApp,
                  icon: const Icon(Icons.send_rounded, size: 16),
                  label: const Text(
                    'Send on WhatsApp',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF25D366), // WhatsApp Green
                    foregroundColor: Colors.white,
                    elevation: 1,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickPercentageButton(String label, double ratio) {
    final targetAmount = (widget.orderTotal * ratio).round();
    final isSelected = _advanceAmount == targetAmount;

    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () {
        setState(() {
          _advanceAmount = targetAmount;
          _regenerateMessage();
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected ? AppConstants.primaryPurple : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected
                ? AppConstants.primaryPurple
                : const Color(0xFFE2DCEB),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
            color: isSelected ? Colors.white : AppConstants.textDark,
          ),
        ),
      ),
    );
  }
}
