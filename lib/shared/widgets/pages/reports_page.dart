import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/navigation/app_router.dart';
import '../../../core/services/transaction_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../features/pos/models/transaction.dart';
import '../atoms/app_card.dart';
import '../atoms/app_shimmer.dart';
import '../atoms/app_text.dart';
import '../molecules/app_app_bar.dart';

class ReportsPage extends ConsumerWidget {
  const ReportsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppAppBar(
        titleWidget: Padding(
          padding: const EdgeInsets.only(left: AppSpacing.sm),
          child: AppText(
            'Analytics',
            variant: AppTextVariant.titleLarge,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(transactionsProvider),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSalesSummary(ref),
              const SizedBox(height: AppSpacing.xl),
              _buildRefundsSection(context, ref),
              const SizedBox(height: AppSpacing.xl),
              _buildTopProducts(ref),
              const SizedBox(height: AppSpacing.xl),
              _buildRecentSales(context, ref),
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSalesSummary(WidgetRef ref) {
    final transactionsAsync = ref.watch(transactionsProvider);

    return transactionsAsync.when(
      data: (transactions) {
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        final weekStart = today.subtract(Duration(days: now.weekday - 1));
        final monthStart = DateTime(now.year, now.month, 1);

        double todayNet = 0, weekNet = 0, monthNet = 0, yearNet = 0;
        int todayCount = 0, weekCount = 0, monthCount = 0, yearCount = 0;

        for (var t in transactions) {
          final isCompleted = t.status == 'Completed';
          final isRefunded = t.status == 'Refunded';

          if (!isCompleted && !isRefunded) continue;

          final amount = isCompleted ? t.total : -t.total;
          final countInc = isCompleted ? 1 : 0;

          if (t.createdAt.isAfter(today)) {
            todayNet += amount;
            todayCount += countInc;
          }
          if (t.createdAt.isAfter(weekStart)) {
            weekNet += amount;
            weekCount += countInc;
          }
          if (t.createdAt.isAfter(monthStart)) {
            monthNet += amount;
            monthCount += countInc;
          }
          if (t.createdAt.year == now.year) {
            yearNet += amount;
            yearCount += countInc;
          }
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                AppText(
                  'Net Revenue',
                  variant: AppTextVariant.titleMedium,
                  fontWeight: FontWeight.bold,
                ),
                const Icon(
                  Icons.insights_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: AppSpacing.md,
              crossAxisSpacing: AppSpacing.md,
              childAspectRatio: 1.5,
              children: [
                _buildSummaryCard(
                  'Today',
                  todayNet,
                  todayCount,
                  AppColors.primary,
                ),
                _buildSummaryCard(
                  'This Week',
                  weekNet,
                  weekCount,
                  Colors.indigo,
                ),
                _buildSummaryCard(
                  'This Month',
                  monthNet,
                  monthCount,
                  Colors.teal,
                ),
                _buildSummaryCard(
                  'This Year',
                  yearNet,
                  yearCount,
                  Colors.amber.shade800,
                ),
              ],
            ),
          ],
        );
      },
      loading: () => _buildSalesSummaryShimmer(),
      error: (e, _) =>
          Center(child: AppText('Error: $e', color: AppColors.error)),
    );
  }

  Widget _buildSummaryCard(
    String title,
    double amount,
    int count,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border(left: BorderSide(color: color, width: 4)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AppText(
            title,
            variant: AppTextVariant.caption,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
          const SizedBox(height: 4),
          AppText(
            'PKR ${amount.toStringAsFixed(0)}',
            variant: AppTextVariant.titleLarge,
            fontWeight: FontWeight.bold,
            color: color,
          ),
          const SizedBox(height: 2),
          AppText(
            '$count sales',
            variant: AppTextVariant.overline,
            color: AppColors.textHint,
          ),
        ],
      ),
    );
  }

  Widget _buildRefundsSection(BuildContext context, WidgetRef ref) {
    final transactionsAsync = ref.watch(transactionsProvider);

    return transactionsAsync.when(
      data: (transactions) {
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);

        final refundedToday = transactions
            .where((t) => t.status == 'Refunded' && t.createdAt.isAfter(today))
            .toList();

        final totalRefundedToday = refundedToday.fold(
          0.0,
          (sum, t) => sum + t.total,
        );

        if (refundedToday.isEmpty) return const SizedBox.shrink();

        return AppCard(
          padding: EdgeInsets.zero,
          child: InkWell(
            onTap: () => context.push(
              AppRouter.transactionHistory,
              extra: {'status': 'Refunded', 'date': 'today'},
            ),
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.assignment_return_rounded,
                      color: Colors.red,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          'Refunds Today',
                          variant: AppTextVariant.bodyMedium,
                          fontWeight: FontWeight.bold,
                        ),
                        AppText(
                          '${refundedToday.length} transactions returned',
                          variant: AppTextVariant.caption,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                  ),
                  Row(
                    children: [
                      AppText(
                        '-PKR ${totalRefundedToday.toStringAsFixed(0)}',
                        variant: AppTextVariant.titleMedium,
                        fontWeight: FontWeight.bold,
                        color: Colors.red,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.textHint,
                        size: 20,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
      loading: () => AppShimmerContainer(
        height: 80,
        width: double.infinity,
        borderRadius: AppSpacing.radiusMd,
      ),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Widget _buildTopProducts(WidgetRef ref) {
    final transactionsAsync = ref.watch(transactionsProvider);

    return transactionsAsync.when(
      data: (transactions) {
        final Map<String, Map<String, dynamic>> productSales = {};

        for (final t in transactions) {
          final isRefunded = t.status == 'Refunded';
          final isCompleted = t.status == 'Completed';
          if (!isCompleted && !isRefunded) continue;

          for (final item in t.items) {
            final id = item.productId;
            final qty = isCompleted ? item.quantity : -item.quantity;
            final rev = isCompleted ? item.subtotal : -item.subtotal;

            if (productSales.containsKey(id)) {
              productSales[id]!['quantity'] += qty;
              productSales[id]!['revenue'] += rev;
            } else {
              productSales[id] = {
                'name': item.name,
                'quantity': qty,
                'revenue': rev,
              };
            }
          }
        }

        final sorted = productSales.entries.toList()
          ..sort((a, b) => b.value['quantity'].compareTo(a.value['quantity']));

        final double maxQty = sorted.isNotEmpty
            ? (sorted.first.value['quantity'] as int).toDouble()
            : 0.0;

        return AppCard(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.star_rounded, color: Colors.amber, size: 20),
                  const SizedBox(width: AppSpacing.sm),
                  AppText(
                    'Top Performing Products',
                    variant: AppTextVariant.titleMedium,
                    fontWeight: FontWeight.bold,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              if (sorted.isEmpty)
                Center(
                  child: AppText(
                    'No sales data yet',
                    color: AppColors.textHint,
                  ),
                )
              else
                ...sorted.take(5).toList().asMap().entries.map((entry) {
                  final rank = entry.key + 1;
                  final data = entry.value.value;
                  return _buildTopProductRow(
                    rank,
                    data['name'],
                    data['quantity'],
                    data['revenue'],
                    maxQty,
                  );
                }),
            ],
          ),
        );
      },
      loading: () => _buildTopProductsShimmer(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Widget _buildTopProductRow(int rank, String name, int qty, double revenue, double maxQty) {
    final ratio = maxQty > 0 ? qty / maxQty : 0.0;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 12,
                backgroundColor: rank == 1 ? Colors.amber : AppColors.background,
                child: AppText(
                  rank.toString(),
                  variant: AppTextVariant.caption,
                  fontWeight: FontWeight.bold,
                  color: rank == 1 ? Colors.white : AppColors.textPrimary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: AppText(
                  name,
                  variant: AppTextVariant.bodyMedium,
                  fontWeight: FontWeight.w600,
                ),
              ),
              AppText(
                'PKR ${revenue.toStringAsFixed(0)}',
                variant: AppTextVariant.bodyMedium,
                fontWeight: FontWeight.bold,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const SizedBox(width: 36),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: ratio,
                    backgroundColor: AppColors.outline,
                    valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                    minHeight: 6,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              AppText(
                '$qty sold',
                variant: AppTextVariant.caption,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRecentSales(BuildContext context, WidgetRef ref) {
    final transactionsAsync = ref.watch(transactionsProvider);

    return transactionsAsync.when(
      data: (transactions) {
        final recent = transactions.take(5).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                AppText(
                  'Recent Transactions',
                  variant: AppTextVariant.titleMedium,
                  fontWeight: FontWeight.bold,
                ),
                TextButton(
                  onPressed: () => context.push(AppRouter.transactionHistory),
                  child: const AppText(
                    'View All',
                    variant: AppTextVariant.bodySmall,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            ...recent.map((t) => _buildRecentSaleTile(context, t)),
          ],
        );
      },
      loading: () => _buildRecentSalesShimmer(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Widget _buildRecentSaleTile(BuildContext context, Transaction t) {
    final isCompleted = t.status == 'Completed';
    final isRefunded = t.status == 'Refunded';

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      child: ListTile(
        onTap: () => context.push(AppRouter.transactionDetails, extra: t),
        leading: CircleAvatar(
          backgroundColor:
              (isCompleted
                      ? Colors.green
                      : (isRefunded ? Colors.red : Colors.orange))
                  .withOpacity(0.1),
          child: Icon(
            isCompleted
                ? Icons.check_rounded
                : (isRefunded
                      ? Icons.assignment_return_rounded
                      : Icons.history_rounded),
            color: isCompleted
                ? Colors.green
                : (isRefunded ? Colors.red : Colors.orange),
            size: 18,
          ),
        ),
        title: AppText(
          'Order #${t.id.split('-').last}',
          variant: AppTextVariant.bodyMedium,
          fontWeight: FontWeight.bold,
        ),
        subtitle: AppText(
          _getTimeAgo(t.createdAt),
          variant: AppTextVariant.caption,
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            AppText(
              '${isRefunded ? "-" : ""}PKR ${t.total.toStringAsFixed(0)}',
              variant: AppTextVariant.bodyMedium,
              fontWeight: FontWeight.bold,
              color: isRefunded ? Colors.red : AppColors.primary,
            ),
            AppText(
              t.paymentMethod.toUpperCase(),
              variant: AppTextVariant.overline,
              color: AppColors.textHint,
            ),
          ],
        ),
      ),
    );
  }

  String _getTimeAgo(DateTime dateTime) {
    final diff = DateTime.now().difference(dateTime);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${dateTime.day}/${dateTime.month}';
  }

  Widget _buildSalesSummaryShimmer() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      mainAxisSpacing: AppSpacing.md,
      crossAxisSpacing: AppSpacing.md,
      childAspectRatio: 1.5,
      children: List.generate(
        4,
        (_) => AppShimmerContainer(
          height: 80,
          width: double.infinity,
          borderRadius: AppSpacing.radiusMd,
        ),
      ),
    );
  }

  Widget _buildTopProductsShimmer() {
    return AppShimmerContainer(
      height: 200,
      width: double.infinity,
      borderRadius: AppSpacing.radiusMd,
    );
  }

  Widget _buildRecentSalesShimmer() {
    return Column(
      children: List.generate(
        3,
        (_) => Padding(
          padding: const EdgeInsets.only(bottom: 8.0),
          child: AppShimmerContainer(
            height: 70,
            width: double.infinity,
            borderRadius: AppSpacing.radiusMd,
          ),
        ),
      ),
    );
  }
}
