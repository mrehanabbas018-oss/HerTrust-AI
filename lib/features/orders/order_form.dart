import 'package:uuid/uuid.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/utils/money.dart';
import '../../core/utils/phone.dart';
import '../customers/customer_model.dart';
import '../payments/payment_model.dart';
import '../customers/customer_repository.dart';
import '../products/product_form.dart';
import '../products/product_model.dart';
import '../products/product_repository.dart';
import 'order_item_model.dart';
import 'order_model.dart';
import 'order_repository.dart';

/// Single-page, fast order entry screen (<30s flow).
/// Includes:
/// - Customer picker with inline creation & auto-filled address
/// - Product line items with quantity steppers (+ / -)
/// - Delivery method & costs
/// - Live calculations:
///     total = sum(qty * price) + delivery_cost
///     profit = sum(qty * (price - cost)) - other_cost - delivery_cost
/// - Resilient error handling (form state preserved if insert fails).
class OrderFormScreen extends ConsumerStatefulWidget {
  const OrderFormScreen({super.key});

  @override
  ConsumerState<OrderFormScreen> createState() => _OrderFormScreenState();
}

class _OrderFormScreenState extends ConsumerState<OrderFormScreen> {
  final _formKey = GlobalKey<FormState>();

  // Customer state
  CustomerModel? _selectedCustomer;
  List<CustomerModel> _customersList = [];

  // Line items state
  final List<OrderItemModel> _items = [];

  // Delivery & Costs state
  DeliveryMethod _deliveryMethod = DeliveryMethod.courier;
  final _addressController = TextEditingController();
  final _deliveryCostController = TextEditingController(text: '200');
  final _otherCostController = TextEditingController(text: '0');
  final _advanceController = TextEditingController(text: '0');
  final _notesController = TextEditingController();

  bool _isSaving = false;
  bool _advanceConfirmed = false;
  PaymentMethod? _advanceMethod;

  @override
  void initState() {
    super.initState();
    _loadCustomers();
  }

  @override
  void deactivate() {
    ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
    super.deactivate();
  }

  @override
  void dispose() {
    _addressController.dispose();
    _deliveryCostController.dispose();
    _otherCostController.dispose();
    _advanceController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadCustomers() async {
    final repo = ref.read(customerRepositoryProvider);
    try {
      final list = (await repo.listAll()).where((c) => !c.blocked).toList();
      if (mounted) {
        setState(() {
          _customersList = list;
          if (_selectedCustomer == null && list.isNotEmpty) {
            _onSelectCustomer(list.first);
          }
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Customers unavailable. Check cloud setup and try reopening the order form.',
            ),
          ),
        );
      }
    }
  }

  void _onSelectCustomer(CustomerModel? customer) {
    setState(() {
      _selectedCustomer = customer;
      if (customer?.address != null && customer!.address!.isNotEmpty) {
        _addressController.text = customer.address!;
      }
    });
  }

  // ---------------------------------------------------------------------------
  // Calculations
  // ---------------------------------------------------------------------------

  int get _itemsSubtotal => _items.fold(0, (sum, item) => sum + item.lineTotal);

  int get _deliveryCost => MoneyUtils.parseRs(_deliveryCostController.text);
  int get _otherCost => MoneyUtils.parseRs(_otherCostController.text);
  int get _advanceAmount => MoneyUtils.parseRs(_advanceController.text);

  /// total = sum(qty * unit_price) + delivery_cost
  int get _calculatedTotal => _itemsSubtotal + _deliveryCost;

  /// profit = sum(qty * (unit_price - unit_cost)) - other_cost - delivery_cost
  int get _calculatedProfit {
    final grossItemProfit = _items.fold(
      0,
      (sum, item) => sum + item.lineProfit,
    );
    return grossItemProfit - _otherCost;
  }

  int get _balanceDue =>
      (_calculatedTotal - (_advanceConfirmed ? _advanceAmount : 0)).clamp(
        0,
        _calculatedTotal,
      );

  // ---------------------------------------------------------------------------
  // Line item handlers
  // ---------------------------------------------------------------------------

  Future<void> _addItem() async {
    final repo = ref.read(productRepositoryProvider);
    // Fetch only active products (archived products are excluded)
    List<ProductModel> activeProducts;
    try {
      activeProducts = await repo.listActive();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Products unavailable. Check cloud setup and retry.'),
          ),
        );
      }
      return;
    }

    if (!mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _ProductPickerSheet(
        activeProducts: activeProducts,
        onProductSelected: (product) {
          setState(() {
            _items.add(
              OrderItemModel(
                productId: product.id,
                productName: product.name,
                quantity: 1,
                unitPrice: product.sellPrice,
                unitCost: product.costPrice,
              ),
            );
          });
          Navigator.pop(ctx);
        },
        onCreateProduct: () async {
          Navigator.pop(ctx);
          final created = await Navigator.push<bool>(
            context,
            MaterialPageRoute(builder: (_) => const ProductFormScreen()),
          );
          if (created == true && mounted) {
            _addItem();
          }
        },
      ),
    );
  }

  void _removeItem(int index) {
    if (_items.length <= 1) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          duration: Duration(seconds: 2),
          content: Text('At least one item is required in the order.'),
        ),
      );
      return;
    }
    setState(() => _items.removeAt(index));
  }

  void _updateQuantity(int index, int delta) {
    final current = _items[index];
    final newQty = (current.quantity + delta).clamp(1, 999);
    setState(() {
      _items[index] = current.copyWith(quantity: newQty);
    });
  }

  // ---------------------------------------------------------------------------
  // Inline Customer Creation
  // ---------------------------------------------------------------------------

  Future<void> _openInlineCustomerDialog() async {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final addressCtrl = TextEditingController();

    final created = await showDialog<CustomerModel>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.person_add_rounded, color: AppConstants.primaryPurple),
            SizedBox(width: 8),
            Text(
              'Quick Add Customer',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                  labelText: 'Customer Name *',
                  hintText: 'e.g. Fatima Ali',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: 'Phone Number (Pak) *',
                  hintText: '0300 1234567',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: addressCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'Delivery Address',
                  hintText: 'House/Shop #, Street, City',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppConstants.primaryPurple,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () async {
              final name = nameCtrl.text.trim();
              final rawPhone = phoneCtrl.text.trim();
              if (name.isEmpty) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(content: Text('Please enter customer name')),
                );
                return;
              }
              if (!PhoneHelper.isValid(rawPhone)) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Please enter a valid 10-13 digit phone number',
                    ),
                  ),
                );
                return;
              }

              final repo = ref.read(customerRepositoryProvider);
              try {
                final customer = await repo.create(
                  name: name,
                  phone: rawPhone,
                  address: addressCtrl.text.trim().isEmpty
                      ? null
                      : addressCtrl.text.trim(),
                );
                if (!ctx.mounted) return;
                Navigator.pop(ctx, customer);
              } catch (e) {
                if (!ctx.mounted) return;
                ScaffoldMessenger.of(ctx)
                    .showSnackBar(SnackBar(content: Text('Error: $e')));
              }
            },
            child: const Text(
              'Save Customer',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (created != null) {
      await _loadCustomers();
      _onSelectCustomer(created);
    }
  }

  // ---------------------------------------------------------------------------
  // Save Order
  // ---------------------------------------------------------------------------

  final String _requestId = const Uuid().v4();
  Future<void> _saveOrder() async {
    if (_isSaving) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    if ([
      _deliveryCostController,
      _otherCostController,
      _advanceController,
    ].any((c) => MoneyUtils.tryParseRs(c.text) == null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Use non-negative whole rupees for costs and advance.'),
        ),
      );
      return;
    }
    if (_selectedCustomer == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select or create a customer first.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          duration: Duration(seconds: 2),
          content: Text('At least one item is required in the order.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_advanceAmount > 0 && (!_advanceConfirmed || _advanceMethod == null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Confirm the advance was received and select its actual payment method.',
          ),
        ),
      );
      return;
    }
    setState(() => _isSaving = true);

    try {
      final repo = ref.read(orderRepositoryProvider);
      final order = await repo.createOrderWithItems(
        requestId: _requestId,
        customerId: _selectedCustomer!.id,
        customer: _selectedCustomer,
        items: _items,
        deliveryMethod: _deliveryMethod,
        deliveryAddress: _addressController.text.trim().isEmpty
            ? null
            : _addressController.text.trim(),
        deliveryCost: _deliveryCost,
        otherCost: _otherCost,
        advanceAmount: _advanceAmount,
        advanceConfirmed: _advanceAmount > 0 && _advanceConfirmed,
        advanceMethod: _advanceAmount > 0 ? _advanceMethod : null,
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF0F9D8A),
            content: Text(
              'Order #${order.id.substring(0, 8)} created successfully!',
            ),
          ),
        );
        ref.invalidate(allOrdersProvider);
        ref.invalidate(ordersListProvider);
        context.pop(true);
      }
    } catch (e) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Order Save Failed'),
            content: Text(
              'Could not save order: $e\n\nYour entered details have been kept safely.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F8FC),
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'New Quick Order',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A1423),
              ),
            ),
            Text(
              'Fast 30-Second Entry',
              style: TextStyle(fontSize: 11, color: Color(0xFF665E73)),
            ),
          ],
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF1A1423)),
          onPressed: () {
            ScaffoldMessenger.of(context).clearSnackBars();
            context.pop();
          },
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: const Color(0xFFECE7F3), height: 1),
        ),
      ),
      body: PopScope(
        onPopInvokedWithResult: (didPop, result) {
          ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
        },
        child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Customer Section
              _buildCustomerCard(),
              const SizedBox(height: 16),

              // 2. Products & Line Items Section
              _buildProductsCard(),
              const SizedBox(height: 16),

              // 3. Delivery & Address Section
              _buildDeliveryCard(),
              const SizedBox(height: 16),

              // 4. Financials & Costs Section
              _buildFinancialsCard(),
              const SizedBox(height: 16),

              // 5. Notes Section
              _buildNotesCard(),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    ),
    bottomNavigationBar: _buildBottomCalculationBar(),
    );
  }

  // ---------------------------------------------------------------------------
  // Section Cards
  // ---------------------------------------------------------------------------

  Widget _buildCustomerCard() {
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.person_rounded,
                    size: 18,
                    color: AppConstants.primaryPurple,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Customer *',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ],
              ),
              TextButton.icon(
                onPressed: _openInlineCustomerDialog,
                icon: const Icon(
                  Icons.add,
                  size: 16,
                  color: AppConstants.primaryPurple,
                ),
                label: const Text(
                  'Add New',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppConstants.primaryPurple,
                  ),
                ),
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
              ),
            ],
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<CustomerModel>(
            initialValue: _selectedCustomer,
            isExpanded: true,
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE2DCEB)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE2DCEB)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: AppConstants.primaryPurple,
                  width: 2,
                ),
              ),
              fillColor: const Color(0xFFF9F8FC),
              filled: true,
            ),
            hint: const Text('Select existing customer'),
            items: _customersList.map((c) {
              return DropdownMenuItem<CustomerModel>(
                value: c,
                child: Row(
                  children: [
                    Text(
                      c.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '(${PhoneHelper.display(c.phone)})',
                      style: const TextStyle(
                        color: Color(0xFF665E73),
                        fontSize: 12,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: c.trustScore >= 70
                            ? const Color(0xFFE6F7F5)
                            : c.trustScore >= 40
                            ? const Color(0xFFFFF3E6)
                            : const Color(0xFFFFECEC),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${c.trustScore}% Trust',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: c.trustScore >= 70
                              ? const Color(0xFF0F9D8A)
                              : c.trustScore >= 40
                              ? const Color(0xFFE65100)
                              : const Color(0xFFC62828),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
            onChanged: _onSelectCustomer,
          ),
        ],
      ),
    );
  }

  Widget _buildProductsCard() {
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.inventory_2_rounded,
                    size: 18,
                    color: AppConstants.primaryPurple,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Products & Items *',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ],
              ),
              TextButton.icon(
                onPressed: _addItem,
                icon: const Icon(
                  Icons.add,
                  size: 16,
                  color: AppConstants.accentTeal,
                ),
                label: const Text(
                  '+ Add Item',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppConstants.accentTeal,
                  ),
                ),
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (_items.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 20),
              alignment: Alignment.center,
              child: const Text(
                'No products added yet. Tap "+ Add Item" to add.',
                style: TextStyle(
                  fontSize: 13,
                  color: Color(0xFF665E73),
                ),
              ),
            )
          else
            ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _items.length,
            separatorBuilder: (_, _) => const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Divider(color: Color(0xFFECE7F3), height: 1),
            ),
            itemBuilder: (context, index) {
              final item = _items[index];
              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Product details
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.productName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                            color: Color(0xFF1A1423),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Text(
                              'Sell: ${formatRs(item.unitPrice)}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF0F9D8A),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Cost: ${formatRs(item.unitCost)}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: Color(0xFF665E73),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Quantity Stepper
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3ECFA),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppConstants.primaryPurple.withValues(
                          alpha: 0.2,
                        ),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.remove,
                            size: 14,
                            color: AppConstants.primaryPurple,
                          ),
                          onPressed: () => _updateQuantity(index, -1),
                          padding: const EdgeInsets.all(4),
                          constraints: const BoxConstraints(
                            minWidth: 28,
                            minHeight: 28,
                          ),
                        ),
                        Text(
                          '${item.quantity}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: AppConstants.primaryPurple,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.add,
                            size: 14,
                            color: AppConstants.primaryPurple,
                          ),
                          onPressed: () => _updateQuantity(index, 1),
                          padding: const EdgeInsets.all(4),
                          constraints: const BoxConstraints(
                            minWidth: 28,
                            minHeight: 28,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 10),

                  // Line total & remove
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        formatRs(item.lineTotal),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                          color: Color(0xFF1A1423),
                        ),
                      ),
                      InkWell(
                        onTap: () => _removeItem(index),
                        child: const Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Icon(
                            Icons.delete_outline,
                            size: 16,
                            color: Colors.grey,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDeliveryCard() {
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
          const Row(
            children: [
              Icon(
                Icons.local_shipping_rounded,
                size: 18,
                color: AppConstants.primaryPurple,
              ),
              SizedBox(width: 8),
              Text(
                'Delivery Method & Address',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Delivery Method Dropdown
          DropdownButtonFormField<DeliveryMethod>(
            initialValue: _deliveryMethod,
            decoration: InputDecoration(
              labelText: 'Delivery Method',
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              fillColor: const Color(0xFFF9F8FC),
              filled: true,
            ),
            items: DeliveryMethod.values.map((m) {
              return DropdownMenuItem<DeliveryMethod>(
                value: m,
                child: Text(m.label, style: const TextStyle(fontSize: 13)),
              );
            }).toList(),
            onChanged: (val) {
              if (val != null) setState(() => _deliveryMethod = val);
            },
          ),
          const SizedBox(height: 12),

          // Address field
          TextField(
            controller: _addressController,
            maxLines: 2,
            style: const TextStyle(fontSize: 13),
            decoration: InputDecoration(
              labelText: 'Delivery Address',
              hintText: 'House/Street/Town, City (Auto-filled from customer)',
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              fillColor: const Color(0xFFF9F8FC),
              filled: true,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFinancialsCard() {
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
          const Row(
            children: [
              Icon(
                Icons.payments_rounded,
                size: 18,
                color: AppConstants.primaryPurple,
              ),
              SizedBox(width: 8),
              Text(
                'Delivery & Advance Payments',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ],
          ),
          const SizedBox(height: 14),

          Row(
            children: [
              // Delivery Cost
              Expanded(
                child: TextField(
                  controller: _deliveryCostController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Delivery Cost (Rs.)',
                    prefixText: 'Rs. ',
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),

              // Other Cost (Packaging)
              Expanded(
                child: TextField(
                  controller: _otherCostController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Packaging Cost',
                    prefixText: 'Rs. ',
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          Material(
            color: Colors.transparent,
            child: CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'I confirm this advance has actually been received',
              ),
              value: _advanceConfirmed,
              onChanged: _isSaving
                  ? null
                  : (value) => setState(() => _advanceConfirmed = value ?? false),
            ),
          ),
          if (_advanceAmount > 0)
            DropdownButtonFormField<PaymentMethod>(
              initialValue: _advanceMethod,
              decoration: const InputDecoration(
                labelText: 'Actual advance payment method',
              ),
              items: PaymentMethod.values
                  .map((m) => DropdownMenuItem(value: m, child: Text(m.value)))
                  .toList(),
              onChanged: _isSaving
                  ? null
                  : (method) => setState(() => _advanceMethod = method),
            ),
          // Advance Amount Received
          TextField(
            controller: _advanceController,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Advance Received (Rs.)',
              prefixText: 'Rs. ',
              helperText: 'Reduces COD risk on high value deliveries',
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotesCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2DCEB)),
      ),
      child: TextField(
        controller: _notesController,
        maxLines: 2,
        decoration: InputDecoration(
          labelText: 'Special Notes / Instructions',
          hintText: 'e.g. Gift packaging, deliver after 5 PM, Trax tracking',
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 10,
          ),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          fillColor: const Color(0xFFF9F8FC),
          filled: true,
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Live Calculation Bottom Bar with Save Button
  // ---------------------------------------------------------------------------

  Widget _buildBottomCalculationBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: Color(0xFFE2DCEB))),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Live financial metrics breakdown
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total (COD)',
                      style: TextStyle(fontSize: 11, color: Color(0xFF665E73)),
                    ),
                    Text(
                      formatRs(_calculatedTotal),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF1A1423),
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Text(
                      'Est. Profit',
                      style: TextStyle(fontSize: 11, color: Color(0xFF665E73)),
                    ),
                    Text(
                      formatRs(_calculatedProfit),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F9D8A),
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      'Balance Due',
                      style: TextStyle(fontSize: 11, color: Color(0xFF665E73)),
                    ),
                    Text(
                      formatRs(_balanceDue),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFE65100),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Big Save Button with Glowing Border and Loading State
            ElevatedButton(
              onPressed: _isSaving ? null : _saveOrder,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppConstants.primaryPurple,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 2,
              ),
              child: _isSaving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.check_circle_rounded, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Save Order & Run Risk Check',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom Sheet for picking active catalog products for order creation.
/// Archived products are intentionally excluded from this list.
class _ProductPickerSheet extends StatefulWidget {
  final List<ProductModel> activeProducts;
  final ValueChanged<ProductModel> onProductSelected;
  final VoidCallback onCreateProduct;

  const _ProductPickerSheet({
    required this.activeProducts,
    required this.onProductSelected,
    required this.onCreateProduct,
  });

  @override
  State<_ProductPickerSheet> createState() => _ProductPickerSheetState();
}

class _ProductPickerSheetState extends State<_ProductPickerSheet> {
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchCtrl.text.trim().toLowerCase();
    final filtered = widget.activeProducts.where((p) {
      return query.isEmpty ||
          p.name.toLowerCase().contains(query) ||
          p.formattedSellPrice.contains(query);
    }).toList();

    return Padding(
      padding: EdgeInsets.only(
        top: 18,
        left: 18,
        right: 18,
        bottom: MediaQuery.of(context).viewInsets.bottom + 18,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Select Product from Catalog',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppConstants.textDark,
                    ),
                  ),
                  Text(
                    '${widget.activeProducts.length} active products available (Archived hidden)',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppConstants.textMuted,
                    ),
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.close, size: 20),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Search bar
          TextField(
            controller: _searchCtrl,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search active catalog...',
              hintStyle: const TextStyle(
                fontSize: 13,
                color: Color(0xFF94A3B8),
              ),
              prefixIcon: const Icon(
                Icons.search,
                size: 18,
                color: AppConstants.primaryPurple,
              ),
              filled: true,
              fillColor: const Color(0xFFFAF9FD),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFFE2DCEB)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFFE2DCEB)),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Product list
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 280),
            child: filtered.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Text(
                        widget.activeProducts.isEmpty
                            ? 'No active products in catalog yet.'
                            : 'No matching active products found.',
                        style: const TextStyle(
                          color: AppConstants.textMuted,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) =>
                        const Divider(height: 1, color: Color(0xFFECE7F3)),
                    itemBuilder: (ctx, idx) {
                      final p = filtered[idx];
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppConstants.primaryPurple.withValues(
                              alpha: 0.08,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            p.isZeroCost
                                ? Icons.design_services_outlined
                                : Icons.inventory_2_outlined,
                            size: 18,
                            color: AppConstants.primaryPurple,
                          ),
                        ),
                        title: Text(
                          p.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                        subtitle: Text(
                          'Cost: ${p.formattedCostPrice}  •  Margin: +${p.formattedMargin} (${p.marginPercent.toStringAsFixed(0)}%)',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF64748B),
                          ),
                        ),
                        trailing: Text(
                          p.formattedSellPrice,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F9D8A),
                          ),
                        ),
                        onTap: () => widget.onProductSelected(p),
                      );
                    },
                  ),
          ),

          const Divider(height: 20),

          // Bottom Action Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: widget.onCreateProduct,
              icon: const Icon(Icons.add, size: 16),
              label: const Text(
                '+ New Product',
                style: TextStyle(fontSize: 12),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppConstants.primaryPurple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
