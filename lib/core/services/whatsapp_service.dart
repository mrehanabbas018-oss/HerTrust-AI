import '../../features/orders/order_model.dart';
import '../utils/money.dart';

import '../utils/share.dart';

/// WhatsApp template generator and sharing engine for HerTrust AI.
///
/// Designed specifically for Pakistani home-based women sellers.
/// All templates use culturally familiar, warm bilingual Urdu/English
/// phrasing with clear financial totals in PKR (no third-party paid APIs).
class WhatsAppService {
  /// Generates and sends a warm Order Confirmation message to the customer.
  static Future<void> sendOrderConfirmation({
    required OrderModel order,
    required String sellerName,
    String? accountDetails,
  }) async {
    final phone = order.customerPhone;
    if (phone == null || phone.isEmpty) return;

    final buffer = StringBuffer();
    final customerName = order.customerName ?? 'Customer';

    buffer.writeln('السلام علیکم $customerName! 🌸');
    buffer.writeln('Aapka order confirm ho gaya hai.');
    buffer.writeln('━━━━━━━━━━━━━━━━━━');
    buffer.writeln(
      '📦 *Order #${order.id.substring(0, order.id.length > 8 ? 8 : order.id.length)}*',
    );
    buffer.writeln('');

    // Line items
    for (final item in order.items) {
      buffer.writeln(
        '• ${item.productName} × ${item.quantity} = ${MoneyUtils.formatRs(item.lineTotal)}',
      );
    }
    buffer.writeln('');

    if (order.deliveryCost > 0) {
      buffer.writeln('🚚 Delivery: ${MoneyUtils.formatRs(order.deliveryCost)}');
    }
    buffer.writeln('💰 *Total: ${MoneyUtils.formatRs(order.total)}*');

    if (order.advanceAmount > 0) {
      buffer.writeln(
        '✅ Advance Paid: ${MoneyUtils.formatRs(order.advanceAmount)}',
      );
      buffer.writeln(
        '💵 *Balance on Delivery (COD): ${MoneyUtils.formatRs(order.balanceDue)}*',
      );
    } else {
      buffer.writeln(
        '💵 *Cash on Delivery: ${MoneyUtils.formatRs(order.total)}*',
      );
    }

    if (order.deliveryAddress != null && order.deliveryAddress!.isNotEmpty) {
      buffer.writeln('');
      buffer.writeln('📍 Delivery Address: ${order.deliveryAddress}');
    }

    if (accountDetails != null &&
        accountDetails.isNotEmpty &&
        order.balanceDue > 0) {
      buffer.writeln('');
      buffer.writeln('💳 *Payment Account:*');
      buffer.writeln(accountDetails);
    }

    buffer.writeln('');
    buffer.writeln('Shukriya for choosing $sellerName! ✨');

    await ShareHelper.openWhatsApp(phone: phone, message: buffer.toString());
  }

  /// Sends a gentle Payment Reminder / Advance Request to the customer.
  static Future<void> sendPaymentReminder({
    required OrderModel order,
    required String sellerName,
    required String accountDetails,
  }) async {
    final phone = order.customerPhone;
    if (phone == null || phone.isEmpty) return;

    final customerName = order.customerName ?? 'Customer';
    final dueAmount = order.balanceDue > 0 ? order.balanceDue : order.total;

    final buffer = StringBuffer();
    buffer.writeln('السلام علیکم $customerName! 🌸');
    buffer.writeln('Umeed hai aap theek hongi.');
    buffer.writeln('');
    buffer.writeln(
      'Aapke order #${order.id.substring(0, order.id.length > 8 ? 8 : order.id.length)} ki payment (${MoneyUtils.formatRs(dueAmount)}) ka reminder hai.',
    );
    buffer.writeln('');
    buffer.writeln('💳 *Payment Details:*');
    buffer.writeln(accountDetails);
    buffer.writeln('');
    buffer.writeln(
      'Payment transfer karke receipt yahan share farma dein taake hum parcel dispatch kar sakein.',
    );
    buffer.writeln('Shukriya, $sellerName ✨');

    await ShareHelper.openWhatsApp(phone: phone, message: buffer.toString());
  }

  /// Sends an Dispatch & Courier Tracking update message to the customer.
  static Future<void> sendDispatchUpdate({
    required OrderModel order,
    required String sellerName,
    String? courierName,
    String? trackingNumber,
  }) async {
    final phone = order.customerPhone;
    if (phone == null || phone.isEmpty) return;

    final customerName = order.customerName ?? 'Customer';
    final buffer = StringBuffer();
    buffer.writeln('السلام علیکم $customerName! 🌸');
    buffer.writeln('Khushkhabri! Aapka order dispatch ho chuka hai 🚚✨');
    buffer.writeln('');
    if (courierName != null && courierName.isNotEmpty) {
      buffer.writeln('📦 Courier: $courierName');
    }
    if (trackingNumber != null && trackingNumber.isNotEmpty) {
      buffer.writeln('🔍 Tracking Number: $trackingNumber');
    }
    if (order.balanceDue > 0) {
      buffer.writeln(
        '💵 Delivery rider ko ${MoneyUtils.formatRs(order.balanceDue)} COD pay karna hoga.',
      );
    }
    buffer.writeln('');
    buffer.writeln(
      'Parcel receive karne ke baad review zaroor dein. Shukriya, $sellerName!',
    );

    await ShareHelper.openWhatsApp(phone: phone, message: buffer.toString());
  }

  /// Sends a Safety Alert to the Seller's Trusted Contact when heading out
  /// for a hand-delivery or meeting a customer (Section 8: Delivery Safety).
  static Future<void> sendDeliverySafetyAlert({
    required String contactPhone,
    required String sellerName,
    required String customerName,
    required String customerPhone,
    required String deliveryAddress,
    String? expectedDurationMinutes,
  }) async {
    final buffer = StringBuffer();
    buffer.writeln('🚨 *HerTrust Delivery Safety Notification*');
    buffer.writeln('From: $sellerName');
    buffer.writeln('━━━━━━━━━━━━━━━━━━');
    buffer.writeln('Mein delivery karne ja rahi hoon. Please track my status:');
    buffer.writeln('');
    buffer.writeln('👤 *Customer:* $customerName');
    buffer.writeln('📞 *Customer Phone:* $customerPhone');
    buffer.writeln('📍 *Location:* $deliveryAddress');
    if (expectedDurationMinutes != null) {
      buffer.writeln(
        '⏳ *Expected Duration:* Approx. $expectedDurationMinutes mins',
      );
    }
    buffer.writeln('');
    buffer.writeln(
      'Agar mein time per respond na karoon toh please mujhe call karein.',
    );

    await ShareHelper.openWhatsApp(
      phone: contactPhone,
      message: buffer.toString(),
    );
  }
}
