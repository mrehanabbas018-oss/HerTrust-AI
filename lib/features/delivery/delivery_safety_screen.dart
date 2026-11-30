import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/utils/money.dart';
import '../orders/order_model.dart';
import '../orders/order_repository.dart';
import 'delivery_model.dart';
import 'delivery_repository.dart';
import 'share_templates.dart';

class DeliverySafetyScreen extends StatefulWidget {
  final String? initialTrustedContactName;
  final String? initialTrustedContactPhone;
  final VoidCallback? onOpenSettings;
  final DeliveryRepository? repository;
  final DeliveryRecord? initialOrder;
  final List<OrderModel>? initialOrders;
  final OrderRepository? orderRepository;

  const DeliverySafetyScreen({
    super.key,
    this.initialTrustedContactName,
    this.initialTrustedContactPhone,
    this.onOpenSettings,
    this.repository,
    this.initialOrder,
    this.initialOrders,
    this.orderRepository,
  });

  @override
  State<DeliverySafetyScreen> createState() => _DeliverySafetyScreenState();
}

class _DeliverySafetyScreenState extends State<DeliverySafetyScreen> {
  static const purple = Color(0xFF5B2A86);
  static const darkPurple = Color(0xFF45206B);

  final _formKey = GlobalKey<FormState>();
  late final DeliveryRepository _repository;

  String deliveryMethod = 'Courier or rider';
  DateTime selectedDate = DateTime.now();
  TimeOfDay selectedTime = TimeOfDay.now();

  final customerController = TextEditingController();
  final phoneController = TextEditingController();
  final addressController = TextEditingController();
  final itemsController = TextEditingController();

  String? trustedContactName;
  String? trustedContactPhone;
  bool loadingContact = false;
  bool loadingDeliveries = false;
  bool loadingOrders = false;
  bool isSaving = false;
  bool retryingCloud = false;
  List<OrderModel> _availableOrders = [];

  String _mapOrderDeliveryMethod(DeliveryMethod method) {
    switch (method) {
      case DeliveryMethod.courier:
        return 'Courier or rider';
      case DeliveryMethod.pickupPoint:
        return 'Pickup point';
      case DeliveryMethod.customerCollects:
        return 'Customer collects';
      case DeliveryMethod.sellerDelivers:
        return 'Seller delivers';
    }
  }

  Future<void> retryCloudSave(DeliveryRecord record) async {
    if (retryingCloud || isSaving) return;
    setState(() => retryingCloud = true);
    try {
      final result = await _repository.saveDelivery(record);
      if (!mounted) return;
      if (_lastSavedRecord?.id == record.id) _lastSavedRecord = result.record;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.isCloudPersisted ? 'Delivery saved to cloud.' : 'Cloud save unavailable. Delivery remains in temporary session memory; retry when connected.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to retry cloud save. Please sign in and retry.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => retryingCloud = false);
    }
  }

  final List<String> methods = [
    'Courier or rider',
    'Pickup point',
    'Customer collects',
    'Seller delivers',
  ];

  final List<String> safetySteps = [
    'Share delivery details with a trusted contact',
    'Confirm the customer name and phone number',
    'Choose a public or well-lit meeting place',
    'Avoid going alone to unfamiliar locations',
    'Keep your phone fully charged',
    'Consider advance payment for first-time customers',
  ];

  final Set<int> completedSteps = {};
  DeliveryRecord? _lastSavedRecord;
  String? _orderId;

  void clearForm() {
    customerController.clear();
    phoneController.clear();
    addressController.clear();
    itemsController.clear();
    setState(() {
      selectedDate = DateTime.now();
      selectedTime = TimeOfDay.now();
      completedSteps.clear();
      _lastSavedRecord = null;
      _orderId = null;
    });
  }

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? DeliveryRepository();
    final order = widget.initialOrder;
    if (order != null) {
      _orderId = order.orderId;
      customerController.text = order.customerName;
      phoneController.text = order.customerPhone;
      addressController.text = order.address;
      itemsController.text = order.items;
      selectedDate = order.deliveryTime;
      selectedTime = TimeOfDay.fromDateTime(order.deliveryTime);
    }
    trustedContactName = widget.initialTrustedContactName;
    trustedContactPhone = widget.initialTrustedContactPhone;

    if (widget.initialOrders != null) {
      _availableOrders = List.from(widget.initialOrders!);
    } else {
      loadActiveOrders();
    }

    if (trustedContactName == null && trustedContactPhone == null) {
      loadTrustedContactFromSupabase();
    }

    loadSavedDeliveries();
  }

  Future<void> loadActiveOrders() async {
    final client = _repository.supabase;
    if (client == null || client.auth.currentUser == null) return;
    try {
      setState(() => loadingOrders = true);
      final repo = widget.orderRepository ?? OrderRepository(client);
      final orders = await repo.listOrders();
      if (!mounted) return;
      setState(() {
        _availableOrders = orders
            .where((o) => o.status != OrderStatus.cancelled)
            .toList();
      });
    } catch (_) {
      // Graceful offline fallback
    } finally {
      if (mounted) setState(() => loadingOrders = false);
    }
  }

  @override
  void didUpdateWidget(covariant DeliverySafetyScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTrustedContactName !=
            oldWidget.initialTrustedContactName ||
        widget.initialTrustedContactPhone !=
            oldWidget.initialTrustedContactPhone) {
      setState(() {
        trustedContactName = widget.initialTrustedContactName;
        trustedContactPhone = widget.initialTrustedContactPhone;
      });
    }
  }

  Future<void> loadTrustedContactFromSupabase() async {
    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      if (user == null) return;

      setState(() => loadingContact = true);

      final data = await client
          .from('sellers')
          .select('trusted_contact_name, trusted_contact_phone')
          .eq('id', user.id)
          .maybeSingle();

      if (!mounted) return;

      if (data != null) {
        setState(() {
          trustedContactName = data['trusted_contact_name'] as String? ?? '';
          trustedContactPhone = data['trusted_contact_phone'] as String? ?? '';
        });
      }
    } catch (_) {
      // Graceful offline fallback
    } finally {
      if (mounted) setState(() => loadingContact = false);
    }
  }

  Future<void> loadSavedDeliveries() async {
    if (loadingDeliveries) return;
    setState(() => loadingDeliveries = true);
    try {
      await _repository.loadDeliveries();
      if (!mounted) return;
      if (_repository.loadError != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_repository.loadError!),
            action: SnackBarAction(
              label: 'Retry',
              onPressed: loadSavedDeliveries,
            ),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to refresh deliveries. Please retry.'),
        ),
      );
    } finally {
      if (mounted) setState(() => loadingDeliveries = false);
    }
  }

  @override
  void dispose() {
    customerController.dispose();
    phoneController.dispose();
    addressController.dispose();
    itemsController.dispose();
    super.dispose();
  }

  String formatDateTimeDisplay(DateTime dt) {
    final year = dt.year;
    final month = dt.month.toString().padLeft(2, '0');
    final day = dt.day.toString().padLeft(2, '0');
    final hourOfPeriod = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '$day/$month/$year at $hourOfPeriod:$minute $period';
  }

  String get formattedDateTime {
    final year = selectedDate.year;
    final month = selectedDate.month.toString().padLeft(2, '0');
    final day = selectedDate.day.toString().padLeft(2, '0');
    final hour = selectedTime.hourOfPeriod == 0
        ? 12
        : selectedTime.hourOfPeriod;
    final minute = selectedTime.minute.toString().padLeft(2, '0');
    final period = selectedTime.period == DayPeriod.am ? 'AM' : 'PM';
    return '$day/$month/$year at $hour:$minute $period';
  }

  DateTime get combinedDateTime {
    return DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
      selectedTime.hour,
      selectedTime.minute,
    );
  }

  Future<void> pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate:
          selectedDate.isBefore(
            DateTime.now().subtract(const Duration(days: 30)),
          )
          ? selectedDate
          : DateTime.now().subtract(const Duration(days: 30)),
      lastDate:
          selectedDate.isAfter(DateTime.now().add(const Duration(days: 180)))
          ? selectedDate
          : DateTime.now().add(const Duration(days: 180)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context)
              .copyWith(colorScheme: ColorScheme.fromSeed(seedColor: purple)),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      setState(() => selectedDate = picked);
    }
  }

  Future<void> pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: selectedTime,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context)
              .copyWith(colorScheme: ColorScheme.fromSeed(seedColor: purple)),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      setState(() => selectedTime = picked);
    }
  }

  String? _validateRequired(String? val, String fieldName) {
    if (val == null || val.trim().isEmpty) {
      return 'Please enter $fieldName';
    }
    return null;
  }

  String? _validatePhone(String? val) {
    final text = val?.trim() ?? '';
    if (text.isEmpty) {
      return 'Please enter customer phone number';
    }
    final digits = text.replaceAll(RegExp(r'[\s\-\+]'), '');
    if (!RegExp(r'^\+?[0-9\s-]+$').hasMatch(text) ||
        !RegExp(r'^\d{10,13}$').hasMatch(digits)) {
      return 'Enter a valid phone number (10-13 digits)';
    }
    return null;
  }

  InputDecoration fieldStyle(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: purple),
      filled: true,
      fillColor: const Color(0xFFFAF8FC),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE8DEEF)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: purple, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFD32F2F)),
      ),
    );
  }

  void populateFormFromRecord(DeliveryRecord record) {
    setState(() {
      _lastSavedRecord = record;
      _orderId = record.orderId;
      customerController.text = record.customerName;
      phoneController.text = record.customerPhone;
      addressController.text = record.address;
      itemsController.text = record.items;
      selectedDate = record.deliveryTime;
      selectedTime = TimeOfDay(
        hour: record.deliveryTime.hour,
        minute: record.deliveryTime.minute,
      );
      deliveryMethod = methods.contains(record.deliveryMethod)
          ? record.deliveryMethod
          : methods.first;
      completedSteps.clear();
      completedSteps.addAll(record.completedSteps);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Loaded delivery for ${record.customerName} into form'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> shareExistingRecord(DeliveryRecord record) async {
    final message = ShareTemplates.deliveryMessage(
      customerName: record.customerName,
      customerPhone: record.customerPhone,
      address: record.address,
      items: record.items,
      dateTime: formatDateTimeDisplay(record.deliveryTime),
      deliveryMethod: record.deliveryMethod,
    );

    try {
      await SharePlus.instance.share(
        ShareParams(text: message, title: 'HerTrust AI - Delivery Safety'),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Share sheet opened for ${record.customerName}. Please confirm sending via your messaging app.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to open share sheet: $error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> shareAndSaveDelivery() async {
    if (isSaving || retryingCloud) return;

    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please correct the highlighted errors'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final record = DeliveryRecord(
      orderId: _orderId,
      customerName: customerController.text.trim(),
      customerPhone: phoneController.text.trim(),
      address: addressController.text.trim(),
      items: itemsController.text.trim(),
      deliveryTime: combinedDateTime,
      deliveryMethod: deliveryMethod,
      completedSteps: completedSteps,
    );

    // Prevent accidental duplicate submission of the same record
    if (_lastSavedRecord != null &&
        _lastSavedRecord!.orderId == record.orderId &&
        _lastSavedRecord!.customerPhone == record.customerPhone &&
        _lastSavedRecord!.customerName == record.customerName &&
        _lastSavedRecord!.deliveryTime == record.deliveryTime &&
        _lastSavedRecord!.deliveryMethod == record.deliveryMethod &&
        _lastSavedRecord!.items == record.items &&
        _lastSavedRecord!.address == record.address) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'This delivery record was already saved. Clear form to enter a new delivery.',
          ),
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(label: 'Clear Form', onPressed: clearForm),
        ),
      );
      return;
    }

    setState(() => isSaving = true);

    try {
      // 1. Persist the delivery record via repository
      final saveResult = await _repository.saveDelivery(record);
      _lastSavedRecord = saveResult.record;
      if (!mounted) return;
      setState(() {});

      // 2. Separate reporting: Saving status
      final String saveNotice = saveResult.isCloudPersisted
          ? 'Cloud Save: Permanently saved to Supabase.'
          : 'Session Save: Stored in temporary session memory only.';

      // 3. Format message
      final message = ShareTemplates.deliveryMessage(
        customerName: record.customerName,
        customerPhone: record.customerPhone,
        address: record.address,
        items: record.items,
        dateTime: formatDateTimeDisplay(record.deliveryTime),
        deliveryMethod: record.deliveryMethod,
      );

      // 4. Trigger native sharing
      await SharePlus.instance.share(
        ShareParams(text: message, title: 'HerTrust AI - Delivery Safety'),
      );

      if (!mounted) return;

      // 5. Separate reporting: Share sheet status (opening sheet does not equal message delivered)
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '$saveNotice Share sheet opened — please confirm sending to your contact.',
          ),
          duration: const Duration(seconds: 6),
          backgroundColor: saveResult.isCloudPersisted
              ? const Color(0xFF2E7D32)
              : const Color(0xFFE65100),
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: 'Clear Form',
            textColor: Colors.white,
            onPressed: clearForm,
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _lastSavedRecord == null
                ? 'Unable to save delivery. Please retry.'
                : 'Delivery retained (${_lastSavedRecord!.isSessionOnly ? 'temporary session only' : 'cloud saved'}). Sharing failed; use Share on the saved record to retry.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasTrustedContact =
        trustedContactName != null &&
        trustedContactName!.trim().isNotEmpty &&
        trustedContactPhone != null &&
        trustedContactPhone!.trim().isNotEmpty;

    final checklistProgress = safetySteps.isEmpty
        ? 0.0
        : completedSteps.length / safetySteps.length;

    final deliveryRecords = _repository.getRecords();

    return Scaffold(
      backgroundColor: const Color(0xFFF8F6FB),
      appBar: AppBar(
        toolbarHeight: 85,
        backgroundColor: darkPurple,
        foregroundColor: Colors.white,
        leading: (ModalRoute.of(context)?.canPop ?? false)
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onPressed: () => Navigator.maybePop(context),
              )
            : null,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Delivery Safety',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            Text(
              'Deliver with more confidence',
              style: TextStyle(fontSize: 13, color: Color(0xFFE9DDF5)),
            ),
          ],
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF45206B), Color(0xFF8956C4)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(18),
              children: [
                // Safety header
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF45206B), Color(0xFF8956C4)],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1F45206B),
                        blurRadius: 14,
                        offset: Offset(0, 5),
                      ),
                    ],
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
                        'Review your delivery plan, pick exact dates/times, and share details with someone you trust.',
                        style: TextStyle(color: Color(0xFFE9DDF5), height: 1.5),
                      ),
                    ],
                  ),
                ),

                // Explicit Session-Only notice if unpersisted records exist
                if (_repository.hasSessionOnlyRecords) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF3E0),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFFFCC80)),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.access_time_outlined,
                          color: Color(0xFFE65100),
                          size: 20,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Temporary Session Storage: 1 or more delivery records are held in session memory only and will not persist across app restarts.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF8D3B00),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 18),

                // Trusted Contact Card retrieved from Settings
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: hasTrustedContact
                          ? const Color(0xFFE0D4EC)
                          : const Color(0xFFF6E1C4),
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x0C45206B),
                        blurRadius: 10,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: hasTrustedContact
                            ? const Color(0xFFF0E6F8)
                            : const Color(0xFFFFF4DF),
                        child: Icon(
                          hasTrustedContact
                              ? Icons.contact_phone_outlined
                              : Icons.warning_amber_rounded,
                          color: hasTrustedContact
                              ? purple
                              : const Color(0xFFB87915),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              hasTrustedContact
                                  ? 'Trusted Contact: ${trustedContactName!}'
                                  : 'No Trusted Contact Set',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: darkPurple,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              hasTrustedContact
                                  ? 'Phone: ${trustedContactPhone!}'
                                  : 'Add a contact in Settings to auto-share safety notices.',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF81758C),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (widget.onOpenSettings != null)
                        TextButton(
                          onPressed: widget.onOpenSettings,
                          child: Text(
                            hasTrustedContact ? 'Change' : 'Settings',
                            style: const TextStyle(
                              color: purple,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                const SizedBox(height: 25),

                // Delivery Method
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
                            'Personal delivery requires extra care. Prefer a public meeting point and keep a trusted contact informed.',
                            style: TextStyle(
                              color: Color(0xFF6B470C),
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 27),

                // Delivery Details Form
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
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x0C45206B),
                        blurRadius: 10,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      DropdownButtonFormField<String?>(
                        key: ValueKey('order_dropdown_$_orderId'),
                        initialValue: _orderId,
                        isExpanded: true,
                        decoration: fieldStyle(
                          'Link to Order (Optional)',
                          Icons.receipt_long_outlined,
                        ),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text(
                              'Standalone delivery (No linked order)',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (_orderId != null &&
                              !_availableOrders.any((o) => o.id == _orderId))
                            DropdownMenuItem<String?>(
                              value: _orderId,
                              child: Text(
                                'Order #${_orderId!.length > 8 ? _orderId!.substring(0, 8) : _orderId}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          for (final order in _availableOrders)
                            DropdownMenuItem<String?>(
                              value: order.id,
                              child: Text(
                                'Order #${order.id.length > 8 ? order.id.substring(0, 8) : order.id} - ${order.customerName ?? 'Customer'} (${formatRs(order.total)})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (selectedId) {
                          setState(() {
                            _orderId = selectedId;
                            if (selectedId != null) {
                              final order = _availableOrders
                                  .cast<OrderModel?>()
                                  .firstWhere(
                                    (o) => o?.id == selectedId,
                                    orElse: () => null,
                                  );
                              if (order != null) {
                                if (order.customerName != null &&
                                    order.customerName!.trim().isNotEmpty) {
                                  customerController.text =
                                      order.customerName!.trim();
                                }
                                if (order.customerPhone != null &&
                                    order.customerPhone!.trim().isNotEmpty) {
                                  phoneController.text =
                                      order.customerPhone!.trim();
                                }
                                if (order.deliveryAddress != null &&
                                    order.deliveryAddress!.trim().isNotEmpty) {
                                  addressController.text =
                                      order.deliveryAddress!.trim();
                                }
                                if (order.items.isNotEmpty) {
                                  itemsController.text = order.items
                                      .map(
                                        (i) =>
                                            '${i.productName} × ${i.quantity}',
                                      )
                                      .join(', ');
                                }
                                if (order.deliveryDueAt != null) {
                                  selectedDate = order.deliveryDueAt!;
                                  selectedTime = TimeOfDay.fromDateTime(
                                    order.deliveryDueAt!,
                                  );
                                }
                                final mapped = _mapOrderDeliveryMethod(
                                  order.deliveryMethod,
                                );
                                if (methods.contains(mapped)) {
                                  deliveryMethod = mapped;
                                }
                              }
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 13),
                      TextFormField(
                        controller: customerController,
                        validator: (v) => _validateRequired(v, 'customer name'),
                        decoration: fieldStyle(
                          'Customer Name',
                          Icons.person_outline,
                        ),
                      ),
                      const SizedBox(height: 13),
                      TextFormField(
                        controller: phoneController,
                        keyboardType: TextInputType.phone,
                        validator: _validatePhone,
                        decoration: fieldStyle(
                          'Customer Phone',
                          Icons.phone_outlined,
                        ),
                      ),
                      const SizedBox(height: 13),
                      TextFormField(
                        controller: addressController,
                        validator: (v) =>
                            _validateRequired(v, 'delivery address'),
                        decoration: fieldStyle(
                          'Delivery Address',
                          Icons.location_on_outlined,
                        ),
                      ),
                      const SizedBox(height: 13),
                      TextFormField(
                        controller: itemsController,
                        validator: (v) => _validateRequired(v, 'order items'),
                        decoration: fieldStyle(
                          'Order Items',
                          Icons.inventory_2_outlined,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Interactive Date & Time Pickers
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: pickDate,
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 14,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFAF8FC),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: const Color(0xFFE8DEEF),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.calendar_month_outlined,
                                      color: purple,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'Date',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: Color(0xFF81758C),
                                            ),
                                          ),
                                          Text(
                                            '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: darkPurple,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: InkWell(
                              onTap: pickTime,
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 14,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFAF8FC),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: const Color(0xFFE8DEEF),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.access_time,
                                      color: purple,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'Time',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: Color(0xFF81758C),
                                            ),
                                          ),
                                          Text(
                                            '${selectedTime.hourOfPeriod == 0 ? 12 : selectedTime.hourOfPeriod}:${selectedTime.minute.toString().padLeft(2, '0')} ${selectedTime.period == DayPeriod.am ? 'AM' : 'PM'}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: darkPurple,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 27),

                // Safety Checklist with Progress Bar
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Safety Checklist',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: darkPurple,
                      ),
                    ),
                    Text(
                      '${completedSteps.length} of ${safetySteps.length} checked',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: purple,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: checklistProgress,
                    minHeight: 7,
                    backgroundColor: const Color(0xFFEAE2F2),
                    valueColor: const AlwaysStoppedAnimation<Color>(purple),
                  ),
                ),

                const SizedBox(height: 12),

                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x0C45206B),
                        blurRadius: 10,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: Column(
                      children: [
                        for (int i = 0; i < safetySteps.length; i++)
                          CheckboxListTile(
                            activeColor: purple,
                            value: completedSteps.contains(i),
                            title: Text(
                              safetySteps[i],
                              style: TextStyle(
                                fontSize: 14,
                                color: completedSteps.contains(i)
                                    ? const Color(0xFF332044)
                                    : const Color(0xFF5A4D66),
                                fontWeight: completedSteps.contains(i)
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                              ),
                            ),
                            controlAffinity: ListTileControlAffinity.leading,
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
                ),

                const SizedBox(height: 24),

                FilledButton.icon(
                  onPressed: isSaving ? null : shareAndSaveDelivery,
                  icon: isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.share_outlined),
                  label: Text(
                    isSaving ? 'Saving Delivery...' : 'Share & Save Delivery',
                    style: const TextStyle(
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

                const SizedBox(height: 10),

                Center(
                  child: TextButton.icon(
                    onPressed: isSaving ? null : clearForm,
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text('Clear Form for New Delivery'),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF6B587B),
                    ),
                  ),
                ),

                const SizedBox(height: 6),

                const Text(
                  'Delivery details are safely saved and formatted for sharing with your trusted contact.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Color(0xFF81758C)),
                ),

                const SizedBox(height: 32),

                // Saved Delivery Records (Supabase & Session history)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Saved Delivery Records',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: darkPurple,
                      ),
                    ),
                    IconButton(
                      icon: (loadingDeliveries || loadingOrders)
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: purple,
                              ),
                            )
                          : const Icon(Icons.refresh, color: purple),
                      tooltip: 'Refresh delivery records from Supabase',
                      onPressed: (loadingDeliveries || loadingOrders)
                          ? null
                          : () {
                              loadSavedDeliveries();
                              if (widget.initialOrders == null) {
                                loadActiveOrders();
                              }
                            },
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                const Row(
                  children: [
                    Icon(
                      Icons.lock_outline,
                      size: 14,
                      color: Color(0xFF81758C),
                    ),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Customer names, phones, and addresses are strictly scoped to your seller account via Row Level Security.',
                        style: TextStyle(
                          fontSize: 11,
                          color: Color(0xFF81758C),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                if (deliveryRecords.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFF0EAF5)),
                    ),
                    child: const Center(
                      child: Text(
                        'No saved delivery records yet.\nComplete your delivery details above to record them.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Color(0xFF81758C),
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                    ),
                  )
                else
                  ...deliveryRecords.map((rec) {
                    final isTemporary = rec.isSessionOnly;
                    final isLinked =
                        rec.orderId != null && rec.orderId!.trim().isNotEmpty;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: isTemporary
                              ? const Color(0xFFFFCC80)
                              : const Color(0xFFE8DEEF),
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x0C45206B),
                            blurRadius: 8,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  rec.customerName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    color: darkPurple,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: isTemporary
                                      ? const Color(0xFFFFF3E0)
                                      : const Color(0xFFE8F5E9),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  isTemporary
                                      ? '⚠️ Session-Only'
                                      : '☁️ Cloud Saved',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: isTemporary
                                        ? const Color(0xFFE65100)
                                        : const Color(0xFF2E7D32),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: isLinked
                                  ? const Color(0xFFF3E5F5)
                                  : const Color(0xFFF1F1F1),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: isLinked
                                    ? const Color(0xFFCE93D8)
                                    : const Color(0xFFE0E0E0),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isLinked
                                      ? Icons.receipt_long
                                      : Icons.local_shipping_outlined,
                                  size: 13,
                                  color: isLinked
                                      ? purple
                                      : const Color(0xFF616161),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  isLinked
                                      ? 'Linked Order #${rec.orderId!.length > 8 ? rec.orderId!.substring(0, 8) : rec.orderId}'
                                      : 'Standalone Delivery',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: isLinked
                                        ? purple
                                        : const Color(0xFF616161),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Phone: ${rec.customerPhone}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF5A4D66),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Address: ${rec.address}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF5A4D66),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Order: ${rec.items}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF5A4D66),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Delivery: ${formatDateTimeDisplay(rec.deliveryTime)} (${rec.deliveryMethod})',
                            style: const TextStyle(
                              fontSize: 12,
                              color: purple,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Divider(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (rec.isSessionOnly)
                                TextButton(
                                  onPressed: retryingCloud || isSaving
                                      ? null
                                      : () => retryCloudSave(rec),
                                  child: Text(
                                    retryingCloud ? 'Saving...' : 'Retry Cloud',
                                  ),
                                ),
                              TextButton.icon(
                                onPressed: () => populateFormFromRecord(rec),
                                icon: const Icon(Icons.edit_note, size: 18),
                                label: const Text('Use in Form'),
                                style: TextButton.styleFrom(
                                  foregroundColor: purple,
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton(
                                icon: const Icon(Icons.share, color: purple),
                                tooltip: 'Share Delivery Info',
                                onPressed: () => shareExistingRecord(rec),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }),

                const SizedBox(height: 25),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
