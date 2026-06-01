import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/receipt_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../features/pos/models/transaction.dart';
import '../atoms/app_button.dart';
import '../atoms/app_card.dart';
import '../atoms/app_text.dart';
import '../molecules/app_app_bar.dart';

class TransactionDetailsPage extends ConsumerWidget {
  final Transaction transaction;

  const TransactionDetailsPage({super.key, required this.transaction});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isRefunded = transaction.status == 'Refunded';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppAppBar(
        titleWidget: Padding(
          padding: const EdgeInsets.only(left: AppSpacing.sm),
          child: AppText(
            'Order Details',
            variant: AppTextVariant.titleLarge,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            _buildStatusHeader(isRefunded),
            const SizedBox(height: AppSpacing.lg),
            _buildOrderInfo(),
            const SizedBox(height: AppSpacing.lg),
            _buildItemsList(),
            const SizedBox(height: AppSpacing.lg),
            _buildPaymentSummary(isRefunded),
            const SizedBox(height: AppSpacing.xl),
            _buildActions(context, ref),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusHeader(bool isRefunded) {
    final color = isRefunded ? AppColors.error : AppColors.success;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isRefunded
                  ? Icons.assignment_return_rounded
                  : Icons.check_circle_rounded,
              color: color,
              size: 32,
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  isRefunded ? 'Order Refunded' : 'Transaction Completed',
                  variant: AppTextVariant.titleMedium,
                  fontWeight: FontWeight.bold,
                ),
                AppText(
                  isRefunded
                      ? 'The total amount was returned'
                      : 'Payment processed successfully',
                  variant: AppTextVariant.caption,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderInfo() {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          _buildInfoRow('Order ID', '#${transaction.id.split('-').last}'),
          const Divider(height: AppSpacing.lg),
          _buildInfoRow('Date', _formatDate(transaction.createdAt)),
          const Divider(height: AppSpacing.lg),
          _buildInfoRow('Payment', transaction.paymentMethod.toUpperCase()),
        ],
      ),
    );
  }

  Widget _buildItemsList() {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppText(
            'Items Ordered',
            variant: AppTextVariant.bodyMedium,
            fontWeight: FontWeight.bold,
          ),
          const SizedBox(height: AppSpacing.lg),
          ...transaction.items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.inventory_2_rounded,
                      size: 20,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          item.name,
                          variant: AppTextVariant.bodyMedium,
                          fontWeight: FontWeight.bold,
                        ),
                        AppText(
                          'PKR ${item.price.toStringAsFixed(0)} × ${item.quantity}',
                          variant: AppTextVariant.caption,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                  ),
                  AppText(
                    'PKR ${item.subtotal.toStringAsFixed(0)}',
                    variant: AppTextVariant.bodyMedium,
                    fontWeight: FontWeight.w600,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentSummary(bool isRefunded) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          _buildSummaryRow(
            'Subtotal',
            'PKR ${transaction.subtotal.toStringAsFixed(0)}',
          ),
          if (transaction.discount > 0)
            _buildSummaryRow(
              'Discount',
              '-PKR ${transaction.discount.toStringAsFixed(0)}',
              color: Colors.red,
            ),
          const Divider(height: AppSpacing.lg),
          _buildSummaryRow(
            'Total Amount',
            '${isRefunded ? "-" : ""}PKR ${transaction.total.toStringAsFixed(0)}',
            isBold: true,
            color: isRefunded ? Colors.red : AppColors.primary,
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        AppText(
          label,
          variant: AppTextVariant.bodySmall,
          color: AppColors.textSecondary,
        ),
        AppText(
          value,
          variant: AppTextVariant.bodySmall,
          fontWeight: FontWeight.bold,
        ),
      ],
    );
  }

  Widget _buildSummaryRow(
    String label,
    String value, {
    bool isBold = false,
    Color? color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          AppText(
            label,
            variant: isBold
                ? AppTextVariant.bodyLarge
                : AppTextVariant.bodyMedium,
          ),
          AppText(
            value,
            variant: isBold
                ? AppTextVariant.titleLarge
                : AppTextVariant.bodyMedium,
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            color: color,
          ),
        ],
      ),
    );
  }

  Widget _buildActions(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        Expanded(
          child: AppButton(
            'Share Receipt',
            variant: AppButtonVariant.secondary,
            onPressed: () => _shareReceipt(ref),
            icon: Icons.share_rounded,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: AppButton(
            'Print Receipt',
            variant: AppButtonVariant.primary,
            onPressed: () => _printReceipt(ref),
            icon: Icons.print_rounded,
          ),
        ),
      ],
    );
  }

  void _shareReceipt(WidgetRef ref) async {
    final receiptService = ref.read(receiptServiceProvider);
    await receiptService.shareReceipt(transaction);
  }

  void _printReceipt(WidgetRef ref) async {
    final receiptService = ref.read(receiptServiceProvider);
    await receiptService.printReceipt(transaction);
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}
