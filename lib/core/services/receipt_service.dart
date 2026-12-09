import '../../features/orders/order_model.dart';
import '../utils/dates.dart';
import '../utils/money.dart';

/// Service for generating formatted text receipts & invoices for HerTrust AI.
///
/// Can be shared via WhatsApp, SMS, or printed using Bluetooth receipt printers.
class ReceiptService {
  /// Generates a monospace-friendly receipt layout.
  static String generateTextReceipt({
    required OrderModel order,
    required String businessName,
    String? sellerPhone,
    String? customNote,
  }) {
    final buffer = StringBuffer();
    const divider = '────────────────────────────────────────';
    const doubleDivider = '════════════════════════════════════════';

    // Header
    buffer.writeln(doubleDivider);
    buffer.writeln(centerText(businessName.toUpperCase(), 40));
    if (sellerPhone != null && sellerPhone.isNotEmpty) {
      buffer.writeln(centerText('Tel: $sellerPhone', 40));
    }
    buffer.writeln(centerText('ORDER INVOICE / RECEIPT', 40));
    buffer.writeln(doubleDivider);

    // Meta details
    buffer.writeln(
      'Invoice No: #${order.id.substring(0, order.id.length > 8 ? 8 : order.id.length)}',
    );
    buffer.writeln('Date:       ${formatDateTime(order.createdAt)}');
    buffer.writeln('Customer:   ${order.customerName ?? 'Walk-in / Online'}');
    if (order.customerPhone != null && order.customerPhone!.isNotEmpty) {
      buffer.writeln('Phone:      ${order.customerPhone}');
    }
    if (order.deliveryAddress != null && order.deliveryAddress!.isNotEmpty) {
      buffer.writeln('Address:    ${order.deliveryAddress}');
    }
    buffer.writeln('Delivery:   ${order.deliveryMethod.label}');
    buffer.writeln(divider);

    // Item Table Header
    buffer.writeln(
      padRight('Item', 20) + padLeft('Qty', 6) + padLeft('Total', 14),
    );
    buffer.writeln(divider);

    // Items
    for (final item in order.items) {
      final name = item.productName.length > 18
          ? '${item.productName.substring(0, 16)}..'
          : item.productName;
      final line =
          padRight(name, 20) +
          padLeft('${item.quantity}', 6) +
          padLeft(MoneyUtils.formatRs(item.lineTotal), 14);
      buffer.writeln(line);
    }
    buffer.writeln(divider);

    // Financial calculations
    buffer.writeln(
      padRight('Items Subtotal:', 24) +
          padLeft(MoneyUtils.formatRs(order.itemsSubtotal), 16),
    );
    if (order.deliveryCost > 0) {
      buffer.writeln(
        padRight('Delivery Fee:', 24) +
            padLeft(MoneyUtils.formatRs(order.deliveryCost), 16),
      );
    }
    // Other direct costs are seller expenses, not additional customer charges.
    // They are already deducted by Profit and must not appear as invoice fees.
    buffer.writeln(doubleDivider);
    buffer.writeln(
      padRight('GRAND TOTAL:', 24) +
          padLeft(MoneyUtils.formatRs(order.total), 16),
    );

    if (order.advanceAmount > 0) {
      buffer.writeln(
        padRight('Total Received:', 24) +
            padLeft(MoneyUtils.formatRs(order.advanceAmount), 16),
      );
      buffer.writeln(
        padRight('BALANCE DUE (COD):', 24) +
            padLeft(MoneyUtils.formatRs(order.balanceDue), 16),
      );
    } else {
      buffer.writeln(
        padRight('PAYMENT DUE (COD):', 24) +
            padLeft(MoneyUtils.formatRs(order.total), 16),
      );
    }
    buffer.writeln(divider);

    // Status & Footer
    buffer.writeln(
      'Payment Status: ${order.paymentStatus.label.toUpperCase()}',
    );
    buffer.writeln('Order Status:   ${order.status.label.toUpperCase()}');
    buffer.writeln(divider);

    if (customNote != null && customNote.isNotEmpty) {
      buffer.writeln('Note: $customNote');
      buffer.writeln(divider);
    }

    buffer.writeln(centerText('Thank you for your business!', 40));
    buffer.writeln(centerText('Powered by HerTrust AI 🌸', 40));
    buffer.writeln(doubleDivider);

    return buffer.toString();
  }

  static String centerText(String text, int width) {
    if (text.length >= width) return text;
    final leftPadding = (width - text.length) ~/ 2;
    final rightPadding = width - text.length - leftPadding;
    return ' ' * leftPadding + text + ' ' * rightPadding;
  }

  static String padRight(String text, int width) {
    if (text.length >= width) return text.substring(0, width);
    return text + ' ' * (width - text.length);
  }

  static String padLeft(String text, int width) {
    if (text.length >= width) return text.substring(0, width);
    return ' ' * (width - text.length) + text;
  }
}
