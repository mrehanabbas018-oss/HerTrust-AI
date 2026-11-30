import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/utils/phone.dart';
import '../../widgets/big_button.dart';
import 'customer_details.dart';
import 'customer_model.dart';
import 'customer_repository.dart';

/// Add / Edit Customer Form Screen.
///
/// Features:
/// - Validation: Name is required, Phone must be 10–13 digits (Pakistani format).
/// - Normalisation: Strips spaces, dashes, and standardises format.
/// - Duplicate prevention: Catches `DuplicateCustomerException` from `unique(seller_id, phone)`
///   and offers a friendly prompt to view or use the existing record.
/// - Inline creation support: Can be opened from the Order Form, popping the newly created
///   [CustomerModel] directly back to the caller.
class CustomerForm extends ConsumerStatefulWidget {
  /// If provided, the form opens in "Edit" mode with fields pre-filled.
  final CustomerModel? customer;

  /// If true, customises button label and behavior for inline creation from an order.
  final bool isInline;

  const CustomerForm({super.key, this.customer, this.isInline = false});

  @override
  ConsumerState<CustomerForm> createState() => _CustomerFormState();
}

class _CustomerFormState extends ConsumerState<CustomerForm> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressController;

  bool _isLoading = false;
  String? _errorMessage;

  bool get _isEditing => widget.customer != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.customer?.name ?? '');
    _phoneController = TextEditingController(
      text: widget.customer != null
          ? PhoneHelper.display(widget.customer!.phone)
          : '',
    );
    _addressController = TextEditingController(
      text: widget.customer?.address ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    // Dismiss keyboard
    FocusScope.of(context).unfocus();

    setState(() => _errorMessage = null);

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isLoading = true);

    final repo = ref.read(customerRepositoryProvider);
    final rawName = _nameController.text.trim();
    final rawPhone = _phoneController.text.trim();
    final rawAddress = _addressController.text.trim();

    try {
      CustomerModel resultCustomer;

      if (_isEditing) {
        final updated = widget.customer!.copyWith(
          name: rawName,
          phone: PhoneHelper.normalise(rawPhone),
          address: rawAddress.isEmpty ? null : rawAddress,
        );
        resultCustomer = await repo.update(updated);
      } else {
        resultCustomer = await repo.create(
          name: rawName,
          phone: rawPhone,
          address: rawAddress.isEmpty ? null : rawAddress,
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(
                Icons.check_circle_rounded,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                _isEditing
                    ? 'Customer updated successfully'
                    : 'Customer added to your book',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          backgroundColor: AppConstants.statusDelivered,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );

      // Pop back, returning the newly created or updated customer
      Navigator.of(context).pop(resultCustomer);
    } on DuplicateCustomerException catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showDuplicateDialog(e.existing);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Could not save customer: ${e.toString()}';
      });
    }
  }

  /// Displays friendly alert when unique(seller_id, phone) constraint is triggered.
  void _showDuplicateDialog(CustomerModel? existing) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        icon: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppConstants.primaryPurpleTint,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.person_search_rounded,
            color: AppConstants.primaryPurple,
            size: 32,
          ),
        ),
        title: const Text(
          'Customer Already Exists',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'A customer with this phone number is already saved in your Customer Book:',
              style: TextStyle(fontSize: 13, color: AppConstants.textMuted),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppConstants.surfaceLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppConstants.borderSubtle),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: AppConstants.primaryPurple,
                    radius: 18,
                    child: Text(
                      existing?.name.isNotEmpty == true
                          ? existing!.name[0].toUpperCase()
                          : 'C',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          existing?.name ?? 'Existing Customer',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: AppConstants.textDark,
                          ),
                        ),
                        Text(
                          PhoneHelper.display(
                            existing?.phone ?? _phoneController.text,
                          ),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppConstants.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Change Number'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppConstants.primaryPurple,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              Navigator.of(ctx).pop(); // close dialog
              if (existing != null) {
                if (widget.isInline) {
                  // If creating inline from order, select this existing customer
                  Navigator.of(context).pop(existing);
                } else {
                  // In customer book, close form and open details of existing record
                  Navigator.of(context).pop();
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) => CustomerDetailsSheet(customer: existing),
                  );
                }
              }
            },
            child: Text(
              widget.isInline ? 'Use This Customer' : 'View Customer',
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppConstants.surfaceLight,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: AppConstants.textDark,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          _isEditing
              ? 'Edit Customer'
              : (widget.isInline ? 'Add New Customer' : 'Add Customer'),
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 18,
            color: AppConstants.textDark,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: AppConstants.borderSubtle, height: 1),
        ),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(AppConstants.spacingMd),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Info banner
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppConstants.primaryPurpleTint,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppConstants.primaryPurple.withValues(alpha: 0.2),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.shield_outlined,
                      color: AppConstants.primaryPurple,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _isEditing
                            ? 'Update customer details. Phone number remains unique in your book.'
                            : 'Save customer details once. They will be auto-suggested on all new orders.',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: AppConstants.primaryPurpleDark,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppConstants.spacingLg),

              if (_errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppConstants.paymentUnpaidBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppConstants.paymentUnpaid.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        color: AppConstants.paymentUnpaid,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppConstants.paymentUnpaid,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppConstants.spacingMd),
              ],

              // 1. Full Name (Required)
              const Text(
                'Customer Name *',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppConstants.textDark,
                ),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  hintText: 'e.g. Ayesha Begum',
                  prefixIcon: const Icon(
                    Icons.person_outline_rounded,
                    color: AppConstants.textMuted,
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: AppConstants.borderSubtle,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: AppConstants.borderSubtle,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: AppConstants.primaryPurple,
                      width: 1.5,
                    ),
                  ),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please enter the customer\'s name';
                  }
                  if (val.trim().length < 2) {
                    return 'Name must be at least 2 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppConstants.spacingMd),

              // 2. Phone Number (Required, Pakistani 10-13 digits)
              const Text(
                'Phone Number *',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppConstants.textDark,
                ),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  hintText: '0300 1234567',
                  prefixIcon: const Icon(
                    Icons.phone_outlined,
                    color: AppConstants.textMuted,
                  ),
                  suffixIcon: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 12,
                    ),
                    child: const Text(
                      '🇵🇰 PK',
                      style: TextStyle(fontSize: 14),
                    ),
                  ),
                  helperText: 'Enter 10 to 13 digits. Spaces and dashes are cleaned automatically.',
                  helperMaxLines: 2,
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: AppConstants.borderSubtle,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: AppConstants.borderSubtle,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: AppConstants.primaryPurple,
                      width: 1.5,
                    ),
                  ),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please enter customer\'s phone number';
                  }
                  return PhoneHelper.validate(val);
                },
              ),
              const SizedBox(height: AppConstants.spacingMd),

              // 3. Delivery Address (Optional)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  Text(
                    'Delivery Address',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppConstants.textDark,
                    ),
                  ),
                  Text(
                    'Optional',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppConstants.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _addressController,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'House/Flat No., Street, Area, City (e.g. House 42, Block 5, Gulshan-e-Iqbal, Karachi)',
                  prefixIcon: const Padding(
                    padding: EdgeInsets.only(bottom: 40),
                    child: Icon(
                      Icons.location_on_outlined,
                      color: AppConstants.textMuted,
                    ),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: AppConstants.borderSubtle,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: AppConstants.borderSubtle,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: AppConstants.primaryPurple,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppConstants.spacingXl),

              // Submit Button
              BigButton(
                label: _isEditing ? 'Save Changes' : 'Save Customer',
                icon: _isEditing
                    ? Icons.save_rounded
                    : Icons.person_add_rounded,
                isLoading: _isLoading,
                onPressed: _submit,
              ),
              const SizedBox(height: AppConstants.spacingMd),
            ],
          ),
        ),
      ),
    );
  }
}
