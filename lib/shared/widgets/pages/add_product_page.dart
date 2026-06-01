import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/services/barcode_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/services/product_service.dart';
import '../atoms/app_text.dart';
import '../atoms/app_button.dart';
import '../atoms/app_text_field.dart';
import '../atoms/app_card.dart';
import '../molecules/app_app_bar.dart';
import '../organisms/barcode_scanner_sheet.dart';

class AddProductPage extends ConsumerStatefulWidget {
  /// Optional prefilled data from a barcode scan.
  /// Keys: 'name', 'sku', 'category', 'barcode_found' (bool as String)
  final Map<String, String>? initialData;

  const AddProductPage({super.key, this.initialData});

  @override
  ConsumerState<AddProductPage> createState() => _AddProductPageState();
}

class _AddProductPageState extends ConsumerState<AddProductPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _stockController = TextEditingController();
  final _minStockController = TextEditingController();
  final _categoryController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _skuController = TextEditingController();
  bool _isLoading = false;
  bool _isFetchingBarcode = false;
  bool? _barcodeFound; // null = no scan; true = found; false = not found

  @override
  void initState() {
    super.initState();
    _prefillFromInitialData();
  }

  void _prefillFromInitialData() {
    final data = widget.initialData;
    if (data == null) return;

    _nameController.text = data['name'] ?? '';
    _skuController.text = data['sku'] ?? '';
    _categoryController.text = data['category'] ?? '';
    _barcodeFound = data['barcode_found'] == 'true';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _minStockController.dispose();
    _categoryController.dispose();
    _descriptionController.dispose();
    _skuController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppAppBar(
        titleWidget: Padding(
          padding: const EdgeInsets.only(left: AppSpacing.lg),
          child: AppText(
            'Add Product',
            variant: AppTextVariant.titleLarge,
            color: AppColors.textPrimary,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Scan barcode banner at top
                _buildScanBanner(),
                if (_barcodeFound != null) const SizedBox(height: AppSpacing.md),
                // Barcode result info banner
                if (_barcodeFound == false) _buildNotFoundBanner(),
                if (_barcodeFound == true) _buildFoundBanner(),
                const SizedBox(height: AppSpacing.md),
                _buildProductForm(),
                const SizedBox(height: AppSpacing.xl),
                _buildActionButtons(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildScanBanner() {
    return InkWell(
      onTap: _isFetchingBarcode ? null : _scanBarcode,
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.primary, AppColors.primaryDark],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: Colors.white.withAlpha(30),
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              ),
              child: _isFetchingBarcode
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.qr_code_scanner, color: Colors.white, size: 20),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    _isFetchingBarcode ? 'Looking up product…' : 'Scan Barcode',
                    variant: AppTextVariant.bodyLarge,
                    color: Colors.white,
                  ),
                  AppText(
                    'Auto-fill name & category from barcode',
                    variant: AppTextVariant.bodySmall,
                    color: Colors.white70,
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.white54, size: 14),
          ],
        ),
      ),
    );
  }

  Widget _buildFoundBanner() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.successContainer,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: AppColors.success.withAlpha(80)),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle_outline, color: AppColors.success, size: 18),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: AppText(
              'Product found! Name & category have been auto-filled. Please enter the price and stock.',
              variant: AppTextVariant.bodySmall,
              color: AppColors.onSuccessContainer,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotFoundBanner() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.warningContainer,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: AppColors.warning.withAlpha(80)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: AppColors.warning, size: 18),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: AppText(
              'Product not found online. SKU/Barcode has been filled — please enter the remaining details manually.',
              variant: AppTextVariant.bodySmall,
              color: AppColors.onWarningContainer,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductForm() {
    return AppCard(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText('Product Information', variant: AppTextVariant.titleLarge),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              label: 'Product Name',
              controller: _nameController,
              hint: 'Enter product name',
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Product name is required';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: 'SKU / Barcode',
              controller: _skuController,
              hint: 'Enter SKU or scan barcode above',
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'SKU / Barcode is required';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    label: 'Price',
                    controller: _priceController,
                    hint: '0.00',
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Price is required';
                      }
                      if (double.tryParse(value) == null) {
                        return 'Enter a valid price';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: AppTextField(
                    label: 'Category',
                    controller: _categoryController,
                    hint: 'e.g., Beverages',
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Category is required';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    label: 'Current Stock',
                    controller: _stockController,
                    hint: '0',
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Stock is required';
                      }
                      if (int.tryParse(value) == null) {
                        return 'Enter a valid number';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: AppTextField(
                    label: 'Minimum Stock',
                    controller: _minStockController,
                    hint: '0',
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Minimum stock is required';
                      }
                      if (int.tryParse(value) == null) {
                        return 'Enter a valid number';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: 'Description',
              controller: _descriptionController,
              hint: 'Enter product description (optional)',
              maxLines: 3,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: AppButton(
            'Cancel',
            variant: AppButtonVariant.secondary,
            onPressed: _isLoading ? null : () => context.pop(),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: AppButton(
            'Add Product',
            variant: AppButtonVariant.primary,
            onPressed: _isLoading ? null : _addProduct,
            loading: _isLoading,
            icon: Icons.add,
          ),
        ),
      ],
    );
  }

  /// Opens the barcode scanner and then fetches product info from Open Food Facts.
  Future<void> _scanBarcode() async {
    await BarcodeScannerSheet.show(
      context,
      onScan: (barcode) async {
        if (mounted) {
          Navigator.pop(context);
          setState(() => _isFetchingBarcode = true);
        }

        final barcodeService = ref.read(barcodeServiceProvider);
        final result = await barcodeService.lookupBarcode(barcode);

        if (mounted) {
          setState(() {
            _isFetchingBarcode = false;
            _barcodeFound = result.found;

            // Always fill SKU with the scanned barcode
            _skuController.text = barcode;

            if (result.found) {
              if (result.displayName.isNotEmpty) {
                _nameController.text = result.displayName;
              }
              if (result.category != null && _categoryController.text.isEmpty) {
                _categoryController.text = result.category!;
              }
            }
          });
        }

        return const ScanResult.success('Scanned successfully');
      },
    );
  }

  Future<void> _addProduct() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final productService = ref.read(productServiceProvider);

      await productService.createProduct(
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
        price: double.parse(_priceController.text),
        sku: _skuController.text.trim(),
        category: _categoryController.text.trim(),
        stock: int.parse(_stockController.text),
        minStock: int.parse(_minStockController.text),
      );

      if (mounted) {
        _showSnackBar('Product added successfully!');
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar('Error adding product: ${e.toString()}');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}
