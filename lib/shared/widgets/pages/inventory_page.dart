import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/services/barcode_service.dart';
import '../../../core/services/product_service.dart';
import '../../../core/services/transaction_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../features/pos/models/product.dart';
import '../atoms/app_button.dart';
import '../atoms/app_card.dart';
import '../atoms/app_icon_button.dart';
import '../atoms/app_search_field.dart';
import '../atoms/app_shimmer.dart';
import '../atoms/app_text.dart';
import '../molecules/app_app_bar.dart';
import '../organisms/barcode_scanner_sheet.dart';

class InventoryPage extends ConsumerStatefulWidget {
  const InventoryPage({super.key});

  @override
  ConsumerState<InventoryPage> createState() => _InventoryPageState();
}

enum InventoryFilter { all, lowStock, outOfStock }

class _InventoryPageState extends ConsumerState<InventoryPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedCategory = 'All';
  InventoryFilter _currentFilter = InventoryFilter.all;
  bool _isScanLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.invalidate(productStatsProvider);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppAppBar(
        titleWidget: Padding(
          padding: const EdgeInsets.only(left: AppSpacing.sm),
          child: AppText(
            'Inventory',
            variant: AppTextVariant.titleLarge,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.sm),
            child: AppIconButton(
              Icons.qr_code_scanner_rounded,
              onPressed: _isScanLoading ? null : _scanAndNavigate,
              tooltip: 'Scan Barcode',
              variant: AppIconButtonVariant.ghost,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.lg),
            child: AppIconButton(
              Icons.add_box_rounded,
              onPressed: () => _navigateToAddProduct(),
              tooltip: 'Add Product',
              variant: AppIconButtonVariant.ghost,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildTopSection(),
          Expanded(child: _buildInventoryList()),
        ],
      ),
    );
  }

  Widget _buildTopSection() {
    return Container(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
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
      child: Column(
        children: [
          _buildStockSummary(),
          const SizedBox(height: AppSpacing.md),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: AppSearchField(
              controller: _searchController,
              hint: 'Search by name, SKU or category...',
              onChanged: (value) => setState(() => _searchQuery = value),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _buildCategoryFilter(),
        ],
      ),
    );
  }

  Widget _buildCategoryFilter() {
    final productsAsync = ref.watch(productsProvider);
    return productsAsync.when(
      data: (products) {
        final categories = [
          'All',
          ...products.map((p) => p.category).toSet().toList(),
        ];
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Row(
            children: categories.map((category) {
              final isSelected = _selectedCategory == category;
              return Padding(
                padding: const EdgeInsets.only(right: AppSpacing.sm),
                child: ChoiceChip(
                  label: AppText(
                    category,
                    variant: AppTextVariant.bodySmall,
                    color: isSelected
                        ? AppColors.onPrimary
                        : AppColors.textPrimary,
                    fontWeight: isSelected
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() {
                      _selectedCategory = category;
                    });
                  },
                  selectedColor: AppColors.primary,
                  backgroundColor: AppColors.background,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    side: BorderSide(
                      color: isSelected ? AppColors.primary : AppColors.outline,
                    ),
                  ),
                  showCheckmark: false,
                ),
              );
            }).toList(),
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Widget _buildStockSummary() {
    final statsAsync = ref.watch(productStatsProvider);
    final transactionsAsync = ref.watch(transactionsProvider);

    final revenue = transactionsAsync.maybeWhen(
      data: (transactions) => transactions
          .where((t) => t.status == 'Completed')
          .fold(0.0, (sum, t) => sum + t.total),
      orElse: () => 0.0,
    );

    return statsAsync.when(
      data: (stats) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: _buildSummaryCard(
                    'Total Items',
                    stats.totalProducts.toString(),
                    Icons.inventory_2_rounded,
                    AppColors.primary,
                    InventoryFilter.all,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _buildSummaryCard(
                    'Revenue',
                    'PKR ${revenue.toStringAsFixed(0)}',
                    Icons.monetization_on_rounded,
                    AppColors.success,
                    null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: _buildSummaryCard(
                    'Low Stock',
                    stats.lowStock.toString(),
                    Icons.warning_amber_rounded,
                    AppColors.warning,
                    InventoryFilter.lowStock,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _buildSummaryCard(
                    'Out of Stock',
                    stats.outOfStock.toString(),
                    Icons.error_outline_rounded,
                    AppColors.error,
                    InventoryFilter.outOfStock,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      loading: () => const SizedBox(
        height: 120,
        child: Center(child: CircularProgressIndicator.adaptive()),
      ),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Widget _buildSummaryCard(
    String label,
    String value,
    IconData icon,
    Color color,
    InventoryFilter? filter,
  ) {
    final bool isSelected = filter != null && _currentFilter == filter;

    return GestureDetector(
      onTap: filter != null
          ? () => setState(() => _currentFilter = filter)
          : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.15) : AppColors.surface,
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          border: Border.all(
            color: isSelected ? color : AppColors.outline,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.xs),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    value,
                    variant: AppTextVariant.titleMedium,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                  AppText(
                    label,
                    variant: AppTextVariant.caption,
                    color: AppColors.textSecondary,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInventoryList() {
    final productsAsync = ref.watch(productsProvider);
    final transactionsAsync = ref.watch(transactionsProvider);

    return productsAsync.when(
      data: (products) {
        if (products.isEmpty) {
          return _buildEmptyState();
        }

        // Calculate sales per product
        final salesData = transactionsAsync.maybeWhen(
          data: (transactions) {
            final Map<String, int> soldMap = {};
            final Map<String, double> revenueMap = {};
            for (var t in transactions.where((t) => t.status == 'Completed')) {
              for (var item in t.items) {
                soldMap[item.productId] =
                    (soldMap[item.productId] ?? 0) + item.quantity;
                revenueMap[item.productId] =
                    (revenueMap[item.productId] ?? 0) + item.subtotal;
              }
            }
            return {'sold': soldMap, 'revenue': revenueMap};
          },
          orElse: () => {
            'sold': <String, int>{},
            'revenue': <String, double>{},
          },
        );

        final soldMap = salesData['sold'] as Map<String, int>;
        final revenueMap = salesData['revenue'] as Map<String, double>;

        var filteredProducts = products.where((product) {
          final matchesSearch =
              product.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              product.sku.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              product.category.toLowerCase().contains(
                _searchQuery.toLowerCase(),
              );

          final matchesCategory =
              _selectedCategory == 'All' ||
              product.category == _selectedCategory;

          bool matchesStockFilter = true;
          if (_currentFilter == InventoryFilter.lowStock) {
            matchesStockFilter =
                product.stock > 0 && product.stock <= product.minStock;
          } else if (_currentFilter == InventoryFilter.outOfStock) {
            matchesStockFilter = product.stock == 0;
          }

          return matchesSearch && matchesCategory && matchesStockFilter;
        }).toList();

        if (filteredProducts.isEmpty) {
          return _buildNoResultsState();
        }

        return ListView.builder(
          padding: const EdgeInsets.all(AppSpacing.lg),
          itemCount: filteredProducts.length,
          itemBuilder: (context, index) {
            final product = filteredProducts[index];
            final unitsSold = soldMap[product.id] ?? 0;
            final productRevenue = revenueMap[product.id] ?? 0.0;
            return _buildProductItem(product, unitsSold, productRevenue);
          },
        );
      },
      loading: () => _buildProductListShimmer(),
      error: (error, stack) =>
          Center(child: AppText('Error: $error', color: AppColors.error)),
    );
  }

  Widget _buildProductItem(Product product, int unitsSold, double revenue) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Dismissible(
        key: Key(product.id),
        direction: DismissDirection.endToStart,
        confirmDismiss: (direction) async {
          return await _showDeleteConfirmation(product);
        },
        onDismissed: (_) => _deleteProduct(product),
        background: _buildDismissibleBackground(),
        child: AppCard(
          padding: EdgeInsets.zero,
          child: InkWell(
            onTap: () => _navigateToViewProduct(product),
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  _buildProductIcon(product.category),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          product.name,
                          variant: AppTextVariant.bodyLarge,
                          fontWeight: FontWeight.bold,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        AppText(
                          'SKU: ${product.sku}',
                          variant: AppTextVariant.caption,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            AppText(
                              'PKR ${product.price.toStringAsFixed(0)}',
                              variant: AppTextVariant.bodyMedium,
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Container(
                              width: 4,
                              height: 4,
                              decoration: const BoxDecoration(
                                color: AppColors.textHint,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Flexible(
                              child: AppText(
                                product.category,
                                variant: AppTextVariant.caption,
                                color: AppColors.textSecondary,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildStockStatus(product.stock, product.minStock),
                      const SizedBox(height: 4),
                      if (unitsSold > 0) ...[
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.trending_up_rounded,
                              size: 12,
                              color: AppColors.success,
                            ),
                            const SizedBox(width: 2),
                            AppText(
                              '$unitsSold sold',
                              variant: AppTextVariant.caption,
                              color: AppColors.success,
                              fontWeight: FontWeight.bold,
                            ),
                          ],
                        ),
                        AppText(
                          'PKR ${revenue.toStringAsFixed(0)} rev',
                          variant: AppTextVariant.overline,
                          color: AppColors.textSecondary,
                        ),
                      ],
                      const SizedBox(height: 2),
                      AppText(
                        'Qty: ${product.stock}',
                        variant: AppTextVariant.bodySmall,
                        fontWeight: FontWeight.bold,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProductIcon(String category) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.05),
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      ),
      child: Icon(
        _getCategoryIcon(category),
        color: AppColors.primary,
        size: 24,
      ),
    );
  }

  IconData _getCategoryIcon(String category) {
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

  Widget _buildStockStatus(int stock, int minStock) {
    if (stock == 0) {
      return _buildStatusBadge('Out', AppColors.error);
    } else if (stock <= minStock) {
      return _buildStatusBadge('Low', AppColors.warning);
    } else {
      return _buildStatusBadge('In Stock', AppColors.success);
    }
  }

  Widget _buildStatusBadge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: AppText(
        label,
        variant: AppTextVariant.caption,
        color: color,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildDismissibleBackground() {
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.error.withOpacity(0.8),
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      child: const Icon(
        Icons.delete_sweep_rounded,
        color: Colors.white,
        size: 28,
      ),
    );
  }

  Future<bool?> _showDeleteConfirmation(Product product) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        ),
        title: AppText(
          'Delete Product?',
          variant: AppTextVariant.titleLarge,
          fontWeight: FontWeight.bold,
        ),
        content: AppText(
          'This will permanently remove "${product.name}" from your inventory.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const AppText('Cancel', color: AppColors.textSecondary),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
            ),
            child: const AppText(
              'Delete',
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteProduct(Product product) async {
    try {
      await ref.read(productServiceProvider).deleteProduct(product.id);
      _showSnackBar('${product.name} removed');
    } catch (e) {
      _showSnackBar('Error: $e');
    }
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.inventory_2_outlined,
            size: 80,
            color: AppColors.textHint.withOpacity(0.5),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppText(
            'Empty Inventory',
            variant: AppTextVariant.titleLarge,
            fontWeight: FontWeight.bold,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppText(
            'Start by adding your first product',
            variant: AppTextVariant.bodyMedium,
            color: AppColors.textSecondary,
          ),
          const SizedBox(height: AppSpacing.xl),
          AppButton(
            'Add Your First Product',
            variant: AppButtonVariant.primary,
            onPressed: () => _navigateToAddProduct(),
            icon: Icons.add_rounded,
          ),
        ],
      ),
    );
  }

  Widget _buildNoResultsState() {
    String message = 'No products found';
    if (_currentFilter == InventoryFilter.lowStock) {
      message = 'No low stock items';
    } else if (_currentFilter == InventoryFilter.outOfStock) {
      message = 'No out of stock items';
    }

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 64,
            color: AppColors.textHint.withOpacity(0.5),
          ),
          const SizedBox(height: AppSpacing.md),
          AppText(message, variant: AppTextVariant.titleMedium),
          AppText(
            'Try a different search, category or filter',
            variant: AppTextVariant.bodySmall,
            color: AppColors.textSecondary,
          ),
        ],
      ),
    );
  }

  Widget _buildProductListShimmer() {
    return ListView.builder(
      padding: const EdgeInsets.all(AppSpacing.lg),
      itemCount: 6,
      itemBuilder: (_, __) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
        child: AppShimmerContainer(
          width: double.infinity,
          height: 100,
          borderRadius: AppSpacing.radiusMd,
        ),
      ),
    );
  }

  void _navigateToAddProduct([Map<String, String>? initialData]) {
    context.push('/home/inventory/add-product', extra: initialData);
  }

  Future<void> _scanAndNavigate() async {
    await BarcodeScannerSheet.show(
      context,
      onScan: (barcode) async {
        if (mounted) {
          Navigator.pop(context);
          setState(() => _isScanLoading = true);
        }

        try {
          final barcodeService = ref.read(barcodeServiceProvider);
          final result = await barcodeService.lookupBarcode(barcode);

          if (mounted) {
            final initialData = <String, String>{
              'sku': barcode,
              'barcode_found': result.found.toString(),
              if (result.found && result.displayName.isNotEmpty)
                'name': result.displayName,
              if (result.found && result.category != null)
                'category': result.category!,
            };
            _navigateToAddProduct(initialData);
          }
        } finally {
          if (mounted) {
            setState(() => _isScanLoading = false);
          }
        }

        return const ScanResult.success('Redirecting...');
      },
    );
  }

  void _navigateToViewProduct(Product product) {
    context.push('/home/inventory/view-product', extra: product);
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
