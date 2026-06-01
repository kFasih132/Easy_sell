import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/services/product_service.dart';
import '../../../core/services/transaction_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../features/pos/models/product.dart';
import '../atoms/app_button.dart';
import '../atoms/app_card.dart';
import '../atoms/app_icon_button.dart';
import '../atoms/app_search_field.dart';
import '../atoms/app_text.dart';
import '../molecules/app_app_bar.dart';
import '../organisms/barcode_scanner_sheet.dart';

class POSPage extends ConsumerStatefulWidget {
  const POSPage({super.key});

  @override
  ConsumerState<POSPage> createState() => _POSPageState();
}

class _POSPageState extends ConsumerState<POSPage> {
  final TextEditingController _searchController = TextEditingController();
  final List<CartItem> _cartItems = [];
  final Set<String> _maxStockWarningsShown = {};
  String _searchQuery = '';
  double _subtotal = 0.0;
  double _tax = 0.0;
  double _discount = 0.0;
  double _total = 0.0;
  int _itemCount = 0;
  bool _isProcessingPayment = false;
  bool _isScanning = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(activeProductsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppAppBar(
        titleWidget: Padding(
          padding: const EdgeInsets.only(left: AppSpacing.sm),
          child: AppText(
            'Point of Sale',
            variant: AppTextVariant.titleLarge,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.lg),
            child: AppIconButton(
              Icons.history_rounded,
              onPressed: () => context.pushNamed('transactionHistory'),
              tooltip: 'Transaction History',
              variant: AppIconButtonVariant.ghost,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildTopBar(),
          Expanded(
            child: productsAsync.when(
              data: (products) {
                final availableProducts = products
                    .where((product) => product.stock > 0)
                    .toList();
                final filteredProducts = _searchQuery.isEmpty
                    ? availableProducts
                    : availableProducts
                          .where(
                            (product) =>
                                product.name.toLowerCase().contains(
                                  _searchQuery.toLowerCase(),
                                ) ||
                                product.category.toLowerCase().contains(
                                  _searchQuery.toLowerCase(),
                                ),
                          )
                          .toList();

                if (filteredProducts.isEmpty) {
                  return _buildEmptyState();
                }

                return _buildProductGrid(filteredProducts);
              },
              loading: () =>
                  const Center(child: CircularProgressIndicator.adaptive()),
              error: (error, stack) => Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 48,
                      color: Colors.red,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppText(
                      'Error: $error',
                      variant: AppTextVariant.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
          ),
          _buildCartSummary(),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(AppSpacing.radiusLg),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
              child: AppSearchField(
                controller: _searchController,
                hint: 'Search products...',
                onChanged: (value) => setState(() => _searchQuery = value),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          _buildActionButton(
            icon: Icons.qr_code_scanner_rounded,
            onTap: _isScanning ? null : _scanToCart,
            color: AppColors.primary,
            isLoading: _isScanning,
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required VoidCallback? onTap,
    required Color color,
    bool isLoading = false,
  }) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: Container(
          width: 48,
          height: 48,
          alignment: Alignment.center,
          child: isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Icon(icon, color: Colors.white, size: 24),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.xl),
            decoration: BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
            ),
            child: Icon(
              _searchQuery.isEmpty
                  ? Icons.inventory_2_outlined
                  : Icons.search_off_rounded,
              size: 64,
              color: AppColors.textHint,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppText(
            _searchQuery.isEmpty
                ? 'No products available'
                : 'No products found',
            variant: AppTextVariant.titleMedium,
            fontWeight: FontWeight.bold,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppText(
            _searchQuery.isEmpty
                ? 'Add products in Inventory to start selling'
                : 'Try adjusting your search terms',
            variant: AppTextVariant.bodyMedium,
            color: AppColors.textSecondary,
          ),
        ],
      ),
    );
  }

  Widget _buildProductGrid(List<Product> products) {
    return GridView.builder(
      padding: const EdgeInsets.all(AppSpacing.lg),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.85,
        crossAxisSpacing: AppSpacing.md,
        mainAxisSpacing: AppSpacing.md,
      ),
      itemCount: products.length,
      itemBuilder: (context, index) {
        final product = products[index];
        return _buildProductCard(product);
      },
    );
  }

  Widget _buildProductCard(Product product) {
    final bool isLowStock = product.stock <= product.minStock;

    return AppCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: () => _addToCart(product),
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 3,
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.05),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppSpacing.radiusMd),
                  ),
                ),
                child: Center(
                  child: Icon(
                    _getProductIcon(product.category),
                    size: 48,
                    color: AppColors.primary.withOpacity(0.5),
                  ),
                ),
              ),
            ),
            Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      product.name,
                      variant: AppTextVariant.bodyLarge,
                      fontWeight: FontWeight.w600,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Spacer(),
                    AppText(
                      'PKR ${product.price.toStringAsFixed(0)}',
                      variant: AppTextVariant.titleMedium,
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: isLowStock
                            ? Colors.orange.withOpacity(0.1)
                            : Colors.green.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusSm,
                        ),
                      ),
                      child: AppText(
                        'Stock: ${product.stock}',
                        variant: AppTextVariant.caption,
                        color: isLowStock ? Colors.orange : Colors.green,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getProductIcon(String category) {
    switch (category.toLowerCase()) {
      case 'beverages':
        return Icons.local_drink_rounded;
      case 'food':
        return Icons.restaurant_rounded;
      case 'snacks':
        return Icons.cookie_rounded;
      case 'desserts':
        return Icons.cake_rounded;
      case 'dairy':
        return Icons.water_drop_rounded;
      case 'produce':
        return Icons.eco_rounded;
      default:
        return Icons.inventory_2_rounded;
    }
  }

  Widget _buildCartSummary() {
    if (_cartItems.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusLg),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 15,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        'Total Amount',
                        variant: AppTextVariant.bodyMedium,
                        color: AppColors.textSecondary,
                      ),
                      AppText(
                        'PKR ${_total.toStringAsFixed(0)}',
                        variant: AppTextVariant.headlineSmall,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                ),
                _buildCartBadge(),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    'Clear',
                    variant: AppButtonVariant.secondary,
                    onPressed: _clearCart,
                    icon: Icons.delete_outline_rounded,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  flex: 2,
                  child: AppButton(
                    'Process Checkout',
                    variant: AppButtonVariant.primary,
                    onPressed: _processPayment,
                    icon: Icons.chevron_right_rounded,
                    loading: _isProcessingPayment,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCartBadge() {
    return InkWell(
      onTap: _showCartItems,
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: AppColors.primary.withOpacity(0.1),
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.shopping_bag_outlined,
              color: AppColors.primary,
              size: 20,
            ),
            const SizedBox(width: AppSpacing.sm),
            AppText(
              '${_cartItems.length} items',
              variant: AppTextVariant.bodyMedium,
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
            ),
          ],
        ),
      ),
    );
  }

  void _addToCart(Product product) {
    setState(() {
      final existingItemIndex = _cartItems.indexWhere(
        (item) => item.id == product.id,
      );

      if (existingItemIndex != -1) {
        if (_cartItems[existingItemIndex].quantity < product.stock) {
          _cartItems[existingItemIndex].quantity++;
          _maxStockWarningsShown.remove(product.id);
        } else {
          if (!_maxStockWarningsShown.contains(product.id)) {
            _showSnackBar('Maximum available stock reached');
            _maxStockWarningsShown.add(product.id);
          }
          return;
        }
      } else {
        _cartItems.add(
          CartItem(
            id: product.id,
            name: product.name,
            price: product.price,
            quantity: 1,
          ),
        );
      }
      _updateTotals();
    });
  }

  void _updateTotals() {
    _subtotal = _cartItems.fold(
      0.0,
      (sum, item) => sum + (item.price * item.quantity),
    );
    _total = _subtotal - _discount;
    _itemCount = _cartItems.fold(0, (sum, item) => sum + item.quantity);
  }

  void _clearCart() {
    setState(() {
      _cartItems.clear();
      _maxStockWarningsShown.clear();
      _updateTotals();
    });
  }

  Future<void> _scanToCart() async {
    final products = ref
        .read(activeProductsProvider)
        .when(
          data: (list) => list,
          loading: () => null,
          error: (_, __) => null,
        );
    if (products == null) {
      _showSnackBar('Product database is not loaded yet');
      return;
    }

    await BarcodeScannerSheet.show(
      context,
      onScan: (barcode) async {
        try {
          final match = products.firstWhere(
            (p) => p.sku == barcode || p.sku.trim() == barcode.trim(),
            orElse: () => throw Exception('Product not found'),
          );

          if (match.stock <= 0) {
            return ScanResult.error('${match.name} is out of stock');
          }

          final existingItemIndex = _cartItems.indexWhere(
            (item) => item.id == match.id,
          );

          if (existingItemIndex != -1) {
            if (_cartItems[existingItemIndex].quantity >= match.stock) {
              return ScanResult.error('${match.name}: maximum stock limit reached');
            }
          }

          if (mounted) {
            _addToCart(match);
          }
          return ScanResult.success('${match.name} added to cart');
        } catch (e) {
          final errMsg = e.toString().replaceAll('Exception: ', '');
          return ScanResult.error(errMsg);
        }
      },
    );
  }

  void _processPayment() async {
    final products = ref
        .read(activeProductsProvider)
        .when(
          data: (list) => list,
          loading: () => <Product>[],
          error: (_, __) => <Product>[],
        );
    List<String> lowStockNames = [];
    for (var item in _cartItems) {
      final product = products.where((p) => p.id == item.id).firstOrNull;
      if (product != null &&
          (product.stock - item.quantity) <= product.minStock) {
        lowStockNames.add(product.name);
      }
    }

    if (lowStockNames.isNotEmpty) {
      _showSnackBar('Low stock alert for: ${lowStockNames.join(", ")}');
    }

    final paymentMethod = await _showPaymentMethodBottomSheet();
    if (paymentMethod == null) return;

    setState(() => _isProcessingPayment = true);

    try {
      await _processTransaction(paymentMethod);
      _showSnackBar('Success! Order completed.');
    } catch (e) {
      _showSnackBar('Payment failed: ${e.toString()}');
    } finally {
      if (mounted) setState(() => _isProcessingPayment = false);
    }
  }

  Future<String?> _showPaymentMethodBottomSheet() async {
    return await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppSpacing.radiusLg),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppColors.textHint.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            AppText(
              'Select Payment',
              variant: AppTextVariant.titleLarge,
              fontWeight: FontWeight.bold,
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildPaymentOption('Cash', Icons.payments_rounded, 'cash'),
            const SizedBox(height: AppSpacing.md),
            _buildPaymentOption(
              'Transfer',
              Icons.account_balance_rounded,
              'transfer',
            ),
            const SizedBox(height: AppSpacing.md),
            _buildPaymentOption('Card', Icons.credit_card_rounded, 'card'),
            const SizedBox(height: AppSpacing.xl),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentOption(String title, IconData icon, String value) {
    return InkWell(
      onTap: () => Navigator.pop(context, value),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.outline),
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primary),
            const SizedBox(width: AppSpacing.md),
            AppText(title, variant: AppTextVariant.bodyLarge),
            const Spacer(),
            const Icon(Icons.chevron_right_rounded, color: AppColors.textHint),
          ],
        ),
      ),
    );
  }

  Future<void> _processTransaction(String paymentMethod) async {
    final transactionService = ref.read(transactionServiceProvider);
    final now = DateTime.now();

    await transactionService.createTransaction(
      transactionId: 'TXN-${now.millisecondsSinceEpoch}',
      items: _cartItems
          .map(
            (item) => {
              'productId': item.id,
              'name': item.name,
              'price': item.price,
              'quantity': item.quantity,
              'subtotal': item.price * item.quantity,
            },
          )
          .toList(),
      subtotal: _subtotal,
      tax: 0,
      discount: _discount,
      total: _total,
      paymentMethod: paymentMethod,
      status: 'Completed',
    );

    ref.invalidate(transactionsProvider);
    ref.invalidate(activeProductsProvider);
    _resetTransaction();
  }

  void _resetTransaction() {
    setState(() {
      _cartItems.clear();
      _maxStockWarningsShown.clear();
      _subtotal = 0.0;
      _total = 0.0;
      _isProcessingPayment = false;
    });
  }

  void _showCartItems() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          height: MediaQuery.of(context).size.height * 0.7,
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppSpacing.radiusLg),
            ),
          ),
          child: Column(
            children: [
              _buildModalHeader('Cart Items'),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  itemCount: _cartItems.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: AppSpacing.md),
                  itemBuilder: (context, index) {
                    final item = _cartItems[index];
                    return _buildCartItemTile(item, setModalState);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModalHeader(String title) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.outline.withOpacity(0.5)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          AppText(
            title,
            variant: AppTextVariant.titleLarge,
            fontWeight: FontWeight.bold,
          ),
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close_rounded),
          ),
        ],
      ),
    );
  }

  Widget _buildCartItemTile(CartItem item, StateSetter setModalState) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  item.name,
                  variant: AppTextVariant.bodyLarge,
                  fontWeight: FontWeight.bold,
                ),
                AppText(
                  'PKR ${item.price.toStringAsFixed(0)}',
                  variant: AppTextVariant.bodySmall,
                ),
              ],
            ),
          ),
          Row(
            children: [
              _buildQtyBtn(Icons.remove, () {
                _updateQuantity(item.id, -1);
                setModalState(() {});
              }),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: AppText(
                  item.quantity.toString(),
                  variant: AppTextVariant.bodyLarge,
                  fontWeight: FontWeight.bold,
                ),
              ),
              _buildQtyBtn(Icons.add, () {
                _updateQuantity(item.id, 1);
                setModalState(() {});
              }),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQtyBtn(IconData icon, VoidCallback onTap) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.outline),
            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          ),
          child: Icon(icon, size: 20),
        ),
      ),
    );
  }

  void _updateQuantity(String itemId, int change) {
    setState(() {
      final idx = _cartItems.indexWhere((item) => item.id == itemId);
      if (idx != -1) {
        if (change > 0) {
          final product = ref
              .read(activeProductsProvider)
              .when(
                data: (list) => list,
                loading: () => null,
                error: (_, __) => null,
              )
              ?.firstWhere((p) => p.id == itemId);
          if (product != null && _cartItems[idx].quantity >= product.stock)
            return;
        }
        _cartItems[idx].quantity += change;
        if (_cartItems[idx].quantity <= 0) _cartItems.removeAt(idx);
        _updateTotals();
      }
    });
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        ),
        margin: const EdgeInsets.all(AppSpacing.lg),
      ),
    );
  }
}

class CartItem {
  final String id;
  final String name;
  final double price;
  int quantity;
  CartItem({
    required this.id,
    required this.name,
    required this.price,
    required this.quantity,
  });
}
