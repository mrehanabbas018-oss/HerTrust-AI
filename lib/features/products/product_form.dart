import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';

import '../../core/utils/money.dart';
import '../../widgets/big_button.dart';
import 'product_model.dart';
import 'product_repository.dart';

/// Product Create & Edit Screen for HerTrust AI (Section 3).
///
/// Features:
/// - Real-time profit and margin calculator as the seller types.
/// - Below-cost warning banner when selling price is less than cost price.
/// - Support for zero-cost products (pure services, tailoring, henna, etc.).
/// - Price sanitisation: strips commas, decimals, and symbols into whole Pakistani Rupees.
/// - Archive action with confirmation dialog (preserves historical order records).
class ProductFormScreen extends ConsumerStatefulWidget {
  /// Existing product to edit, or null when creating a new product.
  final ProductModel? product;

  /// If provided, attempts to load the product by ID when [product] is null.
  final String? productId;

  const ProductFormScreen({super.key, this.product, this.productId});

  @override
  ConsumerState<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends ConsumerState<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _costPriceController;
  late final TextEditingController _sellPriceController;

  bool _isActive = true;
  bool _isLoading = false;
  bool _isInitialLoaded = false;
  ProductModel? _currentProduct;
  String? _errorMessage;

  // Live calculated financial values
  int _liveCostPrice = 0;
  int _liveSellPrice = 0;

  bool get _isEditing => _currentProduct != null || widget.productId != null;

  @override
  void initState() {
    super.initState();
    _currentProduct = widget.product;
    _isActive = _currentProduct?.active ?? true;

    _nameController = TextEditingController(text: _currentProduct?.name ?? '');
    _costPriceController = TextEditingController(
      text: _currentProduct != null ? '${_currentProduct!.costPrice}' : '',
    );
    _sellPriceController = TextEditingController(
      text: _currentProduct != null ? '${_currentProduct!.sellPrice}' : '',
    );

    _liveCostPrice = _currentProduct?.costPrice ?? 0;
    _liveSellPrice = _currentProduct?.sellPrice ?? 0;

    _costPriceController.addListener(_onPriceChanged);
    _sellPriceController.addListener(_onPriceChanged);

    if (_currentProduct == null && widget.productId != null) {
      _loadProductById(widget.productId!);
    } else {
      _isInitialLoaded = true;
    }
  }

  Future<void> _loadProductById(String id) async {
    setState(() => _isLoading = true);
    final repo = ref.read(productRepositoryProvider);
    final fetched = await repo.getById(id);
    if (mounted) {
      setState(() {
        _currentProduct = fetched;
        if (fetched != null) {
          _nameController.text = fetched.name;
          _costPriceController.text = '${fetched.costPrice}';
          _sellPriceController.text = '${fetched.sellPrice}';
          _liveCostPrice = fetched.costPrice;
          _liveSellPrice = fetched.sellPrice;
          _isActive = fetched.active;
        }
        _isInitialLoaded = true;
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _costPriceController.removeListener(_onPriceChanged);
    _sellPriceController.removeListener(_onPriceChanged);
    _nameController.dispose();
    _costPriceController.dispose();
    _sellPriceController.dispose();
    super.dispose();
  }

  void _onPriceChanged() {
    setState(() {
      _liveCostPrice = MoneyUtils.parseRs(_costPriceController.text);
      _liveSellPrice = MoneyUtils.parseRs(_sellPriceController.text);
    });
  }

  // Live computed financial metrics
  int get _liveMargin => _liveSellPrice - _liveCostPrice;
  double get _liveMarginPercent =>
      _liveSellPrice > 0 ? (_liveMargin / _liveSellPrice) * 100.0 : 0.0;
  bool get _isBelowCost =>
      _liveSellPrice > 0 && _liveCostPrice > _liveSellPrice;
  bool get _isZeroCost => _liveCostPrice == 0 && _liveSellPrice > 0;
  int get _lossAmount => _isBelowCost ? (_liveCostPrice - _liveSellPrice) : 0;

  // ---------------------------------------------------------------------------
  // Submission
  // ---------------------------------------------------------------------------

  Future<void> _saveProduct() async {
    if (_isLoading) return;
    if (MoneyUtils.tryParseRs(_costPriceController.text) == null ||
        MoneyUtils.tryParseRs(_sellPriceController.text) == null) {
      setState(
        () => _errorMessage = 'Enter non-negative whole rupees; fractional prices are not supported.',
      );
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _errorMessage = null);

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final cleanName = _nameController.text.trim();
    final costPrice = MoneyUtils.parseRs(_costPriceController.text);
    final sellPrice = MoneyUtils.parseRs(_sellPriceController.text);

    if (sellPrice <= 0) {
      setState(
        () => _errorMessage =
            'Please enter a valid selling price greater than 0.',
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final repo = ref.read(productRepositoryProvider);

      if (_isEditing && _currentProduct != null) {
        final updated = _currentProduct!.copyWith(
          name: cleanName,
          costPrice: costPrice,
          sellPrice: sellPrice,
          active: _isActive,
        );
        await repo.update(updated);
      } else {
        await repo.create(
          name: cleanName,
          costPrice: costPrice,
          sellPrice: sellPrice,
          active: _isActive,
        );
      }

      // Invalidate Riverpod product lists to force instant sync
      ref.invalidate(productsProvider);
      ref.invalidate(allProductsProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _isEditing
                        ? 'Product "$cleanName" updated successfully!'
                        : 'Product "$cleanName" added to catalog!',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            backgroundColor: AppConstants.accentTeal,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
        context.pop(true);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Could not save product: $e';
          _isLoading = false;
        });
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Archiving Actions (Archive instead of delete)
  // ---------------------------------------------------------------------------

  Future<void> _handleArchiveToggle() async {
    if (_currentProduct == null) return;

    final willArchive = _isActive;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(
              willArchive ? Icons.archive_outlined : Icons.unarchive_outlined,
              color: willArchive
                  ? const Color(0xFFE65100)
                  : AppConstants.accentTeal,
              size: 24,
            ),
            const SizedBox(width: 10),
            Text(willArchive ? 'Archive Product?' : 'Restore Product?'),
          ],
        ),
        content: Text(
          willArchive
              ? 'Archiving hides "${_currentProduct!.name}" from new orders and catalog pickers. All past orders and customer receipts are safely preserved.'
              : 'Restore "${_currentProduct!.name}" so it can be added to new orders again?',
          style: const TextStyle(
            fontSize: 14,
            height: 1.4,
            color: AppConstants.textMuted,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppConstants.textMuted),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: willArchive
                  ? const Color(0xFFE65100)
                  : AppConstants.accentTeal,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(willArchive ? 'Archive' : 'Restore'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() => _isLoading = true);
      try {
        final repo = ref.read(productRepositoryProvider);
        if (willArchive) {
          await repo.archive(_currentProduct!.id);
        } else {
          await repo.unarchive(_currentProduct!.id);
        }

        ref.invalidate(productsProvider);
        ref.invalidate(allProductsProvider);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                willArchive
                    ? 'Product archived. Safe from new orders.'
                    : 'Product restored to active catalog.',
              ),
              backgroundColor: willArchive
                  ? const Color(0xFF616161)
                  : AppConstants.accentTeal,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          );
          context.pop(true);
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _errorMessage = 'Failed to update archive status: $e';
            _isLoading = false;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isInitialLoaded && _isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: AppConstants.primaryPurple),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF9F8FC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: AppConstants.textDark,
          ),
          onPressed: () => context.pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _isEditing ? 'Edit Product' : 'Add New Product',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
            ),
            const Text(
              'Section 3 • HerTrust AI Catalog',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: AppConstants.textMuted,
              ),
            ),
          ],
        ),
        actions: [
          if (_isEditing && _currentProduct != null)
            IconButton(
              tooltip: _isActive ? 'Archive Product' : 'Restore Product',
              icon: Icon(
                _isActive ? Icons.archive_outlined : Icons.unarchive_outlined,
                color: _isActive
                    ? const Color(0xFFE65100)
                    : AppConstants.accentTeal,
              ),
              onPressed: _isLoading ? null : _handleArchiveToggle,
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Error banner if any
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
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppConstants.paymentUnpaid,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Main Fields Card
              _buildFieldsCard(),

              const SizedBox(height: 16),

              // Live Profit & Margin Indicator Card
              _buildLiveMarginCard(),

              const SizedBox(height: 16),

              // Active / Archive Status Toggle Card (When Editing)
              if (_isEditing) _buildStatusToggleCard(),

              const SizedBox(height: 24),

              // Action Buttons
              BigButton(
                label: _isLoading
                    ? 'Saving...'
                    : (_isEditing
                          ? 'Update Product'
                          : 'Save Product to Catalog'),
                icon: Icons.check_circle_outline_rounded,
                onPressed: _isLoading ? () {} : _saveProduct,
              ),

              if (_isEditing && _currentProduct != null) ...[
                const SizedBox(height: 12),
                Center(
                  child: TextButton.icon(
                    onPressed: _isLoading ? null : _handleArchiveToggle,
                    icon: Icon(
                      _isActive
                          ? Icons.archive_outlined
                          : Icons.unarchive_outlined,
                      size: 17,
                      color: _isActive
                          ? const Color(0xFFE65100)
                          : AppConstants.accentTeal,
                    ),
                    label: Text(
                      _isActive
                          ? 'Archive This Product Instead of Deleting'
                          : 'Restore to Active Catalog',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _isActive
                            ? const Color(0xFFE65100)
                            : AppConstants.accentTeal,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Form Fields Card
  // ---------------------------------------------------------------------------

  Widget _buildFieldsCard() {
    return Container(
      padding: const EdgeInsets.all(18),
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
                Icons.inventory_2_rounded,
                size: 18,
                color: AppConstants.primaryPurple,
              ),
              SizedBox(width: 8),
              Text(
                'Product Details',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.bold,
                  color: AppConstants.textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Product Name
          const Text(
            'Product / Service Name *',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppConstants.textDark,
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              hintText: 'e.g. Lawn 3-Piece Stitched Suit',
              hintStyle: const TextStyle(
                color: Color(0xFF94A3B8),
                fontSize: 13.5,
              ),
              filled: true,
              fillColor: const Color(0xFFFAF9FD),
              prefixIcon: const Icon(
                Icons.label_outline_rounded,
                size: 20,
                color: AppConstants.primaryPurple,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFFE2DCEB)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFFE2DCEB)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(
                  color: AppConstants.primaryPurple,
                  width: 1.5,
                ),
              ),
            ),
            validator: (val) {
              if (val == null || val.trim().isEmpty) {
                return 'Please enter product name.';
              }
              return null;
            },
          ),

          const SizedBox(height: 16),

          // Cost Price & Selling Price Rows
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Cost Price Field
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: const [
                        Text(
                          'Cost Price (PKR)',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppConstants.textDark,
                          ),
                        ),
                        SizedBox(width: 4),
                        Tooltip(
                          message: 'What you spend on cloth, ingredients or supplies. Enter 0 for pure skill/services.',
                          child: Icon(
                            Icons.info_outline_rounded,
                            size: 14,
                            color: AppConstants.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _costPriceController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                      ],
                      decoration: InputDecoration(
                        hintText: 'e.g. 1,600',
                        hintStyle: const TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 13,
                        ),
                        filled: true,
                        fillColor: const Color(0xFFFAF9FD),
                        prefixText: 'Rs. ',
                        prefixStyle: const TextStyle(
                          color: AppConstants.textDark,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(
                            color: Color(0xFFE2DCEB),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(
                            color: Color(0xFFE2DCEB),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(
                            color: AppConstants.primaryPurple,
                            width: 1.5,
                          ),
                        ),
                      ),
                      validator: (val) {
                        if (val != null && val.trim().isNotEmpty) {
                          final parsed = MoneyUtils.parseRs(val);
                          if (parsed < 0) return 'Cannot be negative';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Enter 0 for pure services',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: AppConstants.textMuted,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 14),

              // Selling Price Field
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Selling Price (PKR) *',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppConstants.textDark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _sellPriceController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                      ],
                      decoration: InputDecoration(
                        hintText: 'e.g. 2,400',
                        hintStyle: const TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 13,
                        ),
                        filled: true,
                        fillColor: const Color(0xFFFAF9FD),
                        prefixText: 'Rs. ',
                        prefixStyle: const TextStyle(
                          color: AppConstants.textDark,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(
                            color: Color(0xFFE2DCEB),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(
                            color: Color(0xFFE2DCEB),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(
                            color: AppConstants.primaryPurple,
                            width: 1.5,
                          ),
                        ),
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Required';
                        }
                        final parsed = MoneyUtils.parseRs(val);
                        if (parsed <= 0) {
                          return 'Must be > 0';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'What customer pays',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: AppConstants.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Live Profit & Margin Indicator Card
  // ---------------------------------------------------------------------------

  Widget _buildLiveMarginCard() {
    // Dynamic appearance depending on margin safety
    final Color cardBg;
    final Color cardBorder;
    final Color badgeBg;
    final Color badgeText;

    if (_isBelowCost) {
      cardBg = const Color(0xFFFFF5F5);
      cardBorder = const Color(0xFFFEB2B2);
      badgeBg = const Color(0xFFFED7D7);
      badgeText = const Color(0xFFC53030);
    } else if (_isZeroCost) {
      cardBg = const Color(0xFFF0FDF4);
      cardBorder = const Color(0xFFBBF7D0);
      badgeBg = const Color(0xFFDCFCE7);
      badgeText = const Color(0xFF166534);
    } else {
      cardBg = const Color(0xFFF9F7FC);
      cardBorder = const Color(0xFFE9D8FD);
      badgeBg = const Color(0xFFE9D8FD);
      badgeText = AppConstants.primaryPurple;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cardBorder, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    _isBelowCost
                        ? Icons.warning_amber_rounded
                        : (_isZeroCost
                              ? Icons.auto_awesome_rounded
                              : Icons.calculate_outlined),
                    size: 19,
                    color: _isBelowCost
                        ? const Color(0xFFC53030)
                        : (_isZeroCost
                              ? const Color(0xFF166534)
                              : AppConstants.primaryPurple),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Live Profit & Margin Hint',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: _isBelowCost
                          ? const Color(0xFFC53030)
                          : (_isZeroCost
                                ? const Color(0xFF166534)
                                : AppConstants.primaryPurple),
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _liveSellPrice <= 0
                      ? 'Awaiting Price'
                      : (_isBelowCost
                            ? 'Loss (-${_liveMarginPercent.abs().toStringAsFixed(1)}%)'
                            : '${_liveMarginPercent.toStringAsFixed(1)}% Margin'),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: badgeText,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Live Metrics Row
          Row(
            children: [
              Expanded(
                child: _buildMetricMini(
                  label: 'Unit Profit',
                  value: _liveSellPrice <= 0
                      ? 'Rs. 0'
                      : (_isBelowCost
                            ? '-${MoneyUtils.formatRs(_lossAmount)}'
                            : MoneyUtils.formatRs(_liveMargin)),
                  color: _isBelowCost
                      ? const Color(0xFFC53030)
                      : const Color(0xFF0F9D8A),
                ),
              ),
              Container(height: 28, width: 1, color: cardBorder),
              Expanded(
                child: _buildMetricMini(
                  label: 'Gross Margin',
                  value: _liveSellPrice <= 0
                      ? '0%'
                      : '${_liveMarginPercent.toStringAsFixed(1)}%',
                  color: _isBelowCost
                      ? const Color(0xFFC53030)
                      : AppConstants.primaryPurple,
                ),
              ),
              Container(height: 28, width: 1, color: cardBorder),
              Expanded(
                child: _buildMetricMini(
                  label: 'Cost Share',
                  value: _liveSellPrice <= 0
                      ? '0%'
                      : '${((_liveCostPrice / _liveSellPrice) * 100).clamp(0, 999).toStringAsFixed(0)}%',
                  color: AppConstants.textMuted,
                ),
              ),
            ],
          ),

          // Below-Cost Warning Notice Banner
          if (_isBelowCost) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF5F5),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFFEB2B2)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 16,
                    color: Color(0xFFC53030),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Warning: Selling below cost! You will lose ${MoneyUtils.formatRs(_lossAmount)} on every sale.',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFC53030),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else if (_isZeroCost) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFBBF7D0)),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.check_circle_outline_rounded,
                    size: 16,
                    color: Color(0xFF166534),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Pure Service / Handcraft: 100% margin recorded with zero raw material cost.',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF166534),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMetricMini({
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: AppConstants.textMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Status Toggle Card
  // ---------------------------------------------------------------------------

  Widget _buildStatusToggleCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2DCEB)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(
                _isActive ? Icons.check_circle_rounded : Icons.archive_outlined,
                color: _isActive
                    ? AppConstants.statusDelivered
                    : AppConstants.statusCancelled,
                size: 20,
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _isActive
                        ? 'Active in Catalog'
                        : 'Archived (Hidden from Orders)',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: AppConstants.textDark,
                    ),
                  ),
                  Text(
                    _isActive
                        ? 'Available to pick in order forms'
                        : 'Existing orders still keep records',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppConstants.textMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Switch.adaptive(
            value: _isActive,
            activeThumbColor: AppConstants.accentTeal,
            onChanged: (val) {
              setState(() => _isActive = val);
            },
          ),
        ],
      ),
    );
  }
}
