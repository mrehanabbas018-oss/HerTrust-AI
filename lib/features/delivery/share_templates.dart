
class ShareTemplates {
  static String deliveryMessage({
    required String customerName,
    required String customerPhone,
    required String address,
    required String items,
    required String dateTime,
    required String deliveryMethod,
  }) {
    return '''
Delivery details for my safety.

Customer: $customerName
Phone: $customerPhone
Address: $address
Order: $items
Time: $dateTime
Delivery method: $deliveryMethod

Sent from HerTrust AI
''';
  }
}
