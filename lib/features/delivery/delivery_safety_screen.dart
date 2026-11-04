
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'share_templates.dart';

class DeliverySafetyScreen extends StatefulWidget {
  const DeliverySafetyScreen({super.key});

  @override
  State<DeliverySafetyScreen> createState() =>
      _DeliverySafetyScreenState();
}

class _DeliverySafetyScreenState
    extends State<DeliverySafetyScreen> {
  static const purple = Color(0xFF5B2A86);
  static const darkPurple = Color(0xFF45206B);

  String deliveryMethod = 'Courier or rider';

  final customerController = TextEditingController();
  final phoneController = TextEditingController();
  final addressController = TextEditingController();
  final itemsController = TextEditingController();
  final timeController = TextEditingController();

  final List<String> methods = [
    'Pickup point',
    'Courier or rider',
    'Customer collects',
    'Seller delivers',
  ];

  final List<String> safetySteps = [
    'Share delivery details with a trusted contact',
    'Confirm the customer name and phone number',
    'Choose a public or well-lit meeting place',
    'Avoid going alone to unfamiliar locations',
    'Keep your phone charged',
    'Consider advance payment for first-time customers',
  ];

  final Set<int> completedSteps = {};

  @override
  void dispose() {
    customerController.dispose();
    phoneController.dispose();
    addressController.dispose();
    itemsController.dispose();
    timeController.dispose();
    super.dispose();
  }

  InputDecoration fieldStyle(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: purple),
      filled: true,
      fillColor: const Color(0xFFFAF8FC),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: Color(0xFFE8DEEF),
        ),
      ),
    );
  }

  Future<void> shareDelivery() async {
    if (customerController.text.trim().isEmpty ||
        phoneController.text.trim().isEmpty ||
        addressController.text.trim().isEmpty ||
        itemsController.text.trim().isEmpty ||
        timeController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please complete the delivery details'),
        ),
      );
      return;
    }

    final message = ShareTemplates.deliveryMessage(
      customerName: customerController.text.trim(),
      customerPhone: phoneController.text.trim(),
      address: addressController.text.trim(),
      items: itemsController.text.trim(),
      dateTime: timeController.text.trim(),
      deliveryMethod: deliveryMethod,
    );

    try {
      await SharePlus.instance.share(
        ShareParams(
          text: message,
          title: 'HerTrust AI - Delivery Safety',
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to open sharing options'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F6FB),
      appBar: AppBar(
        toolbarHeight: 85,
        backgroundColor: darkPurple,
        foregroundColor: Colors.white,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Delivery Safety',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              'Deliver with more confidence',
              style: TextStyle(
                fontSize: 13,
                color: Color(0xFFE9DDF5),
              ),
            ),
          ],
        ),
      ),

      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [

              // Safety header
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF45206B),
                      Color(0xFF8956C4),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.shield_outlined,
                      color: Colors.white,
                      size: 38,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Your safety comes first',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Review your delivery plan and share '
                      'details with someone you trust.',
                      style: TextStyle(
                        color: Color(0xFFE9DDF5),
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              const Text(
                'Delivery Method',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: darkPurple,
                ),
              ),

              const SizedBox(height: 12),

              Wrap(
                spacing: 9,
                runSpacing: 9,
                children: methods.map((method) {
                  final selected = deliveryMethod == method;

                  return ChoiceChip(
                    label: Text(method),
                    selected: selected,
                    showCheckmark: false,
                    selectedColor: purple,
                    backgroundColor: Colors.white,
                    labelStyle: TextStyle(
                      color: selected ? Colors.white : darkPurple,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) {
                      setState(() {
                        deliveryMethod = method;
                      });
                    },
                  );
                }).toList(),
              ),

              if (deliveryMethod == 'Seller delivers')
                Container(
                  margin: const EdgeInsets.only(top: 14),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF4DF),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: Color(0xFFB87915),
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Personal delivery requires extra care. '
                          'Prefer a public meeting point and '
                          'keep a trusted contact informed.',
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 27),

              const Text(
                'Delivery Details',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: darkPurple,
                ),
              ),

              const SizedBox(height: 12),

              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    TextField(
                      controller: customerController,
                      decoration: fieldStyle(
                        'Customer Name',
                        Icons.person_outline,
                      ),
                    ),
                    const SizedBox(height: 13),
                    TextField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: fieldStyle(
                        'Customer Phone',
                        Icons.phone_outlined,
                      ),
                    ),
                    const SizedBox(height: 13),
                    TextField(
                      controller: addressController,
                      decoration: fieldStyle(
                        'Delivery Address',
                        Icons.location_on_outlined,
                      ),
                    ),
                    const SizedBox(height: 13),
                    TextField(
                      controller: itemsController,
                      decoration: fieldStyle(
                        'Order Items',
                        Icons.inventory_2_outlined,
                      ),
                    ),
                    const SizedBox(height: 13),
                    TextField(
                      controller: timeController,
                      decoration: fieldStyle(
                        'Delivery Date & Time',
                        Icons.calendar_month_outlined,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 27),

              const Text(
                'Safety Checklist',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: darkPurple,
                ),
              ),

              const SizedBox(height: 12),

              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    for (int i = 0; i < safetySteps.length; i++)
                      CheckboxListTile(
                        activeColor: purple,
                        value: completedSteps.contains(i),
                        title: Text(
                          safetySteps[i],
                          style: const TextStyle(fontSize: 14),
                        ),
                        controlAffinity:
                            ListTileControlAffinity.leading,
                        onChanged: (checked) {
                          setState(() {
                            if (checked == true) {
                              completedSteps.add(i);
                            } else {
                              completedSteps.remove(i);
                            }
                          });
                        },
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              FilledButton.icon(
                onPressed: shareDelivery,
                icon: const Icon(Icons.share_outlined),
                label: const Text(
                  'Share Delivery Details',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: purple,
                  minimumSize: const Size.fromHeight(56),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              const Text(
                'Choose your trusted contact in the sharing app. '
                'Only share personal details with someone you trust.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: Color(0xFF81758C),
                ),
              ),

              const SizedBox(height: 25),
            ],
          ),
        ),
      ),
    );
  }
}
