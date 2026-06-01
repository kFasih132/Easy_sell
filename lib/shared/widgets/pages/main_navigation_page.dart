import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/navigation/app_router.dart';
import '../../../core/services/product_service.dart';
import '../../../core/services/transaction_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../features/pos/models/transaction.dart';
import '../atoms/app_card.dart';
import '../atoms/app_shimmer.dart';
import '../atoms/app_text.dart';
import '../molecules/app_bottom_navigation.dart';
import 'ai_analytics_page.dart';
import 'inventory_page.dart';
import 'pos_page.dart';
import 'reports_page.dart';
import 'settings_page.dart';

class MainNavigationPage extends ConsumerStatefulWidget {
  const MainNavigationPage({super.key});

  @override
  ConsumerState<MainNavigationPage> createState() => _MainNavigationPageState();
}

class _MainNavigationPageState extends ConsumerState<MainNavigationPage> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: _buildCurrentPage(),
      bottomNavigationBar: AppBottomNavigation(
        currentIndex: _currentIndex,
        items: const [
          AppBottomNavigationItem(icon: Icons.dashboard_rounded, label: 'Home'),
          AppBottomNavigationItem(
            icon: Icons.point_of_sale_rounded,
            label: 'POS',
          ),
          AppBottomNavigationItem(
            icon: Icons.inventory_2_rounded,
            label: 'Inventory',
          ),
          AppBottomNavigationItem(
            icon: Icons.analytics_rounded,
            label: 'Reports',
          ),
          AppBottomNavigationItem(
            icon: Icons.auto_awesome_rounded,
            label: 'AI',
          ),
          AppBottomNavigationItem(
            icon: Icons.settings_rounded,
            label: 'Settings',
          ),
        ],
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
      ),
    );
  }

  Widget _buildHomePage() {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(transactionsProvider);
          ref.invalidate(productStatsProvider);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: AppSpacing.xl),
              _buildQuickStats(),
              const SizedBox(height: AppSpacing.xl),
              _buildAnalyticsChart(),
              const SizedBox(height: AppSpacing.xl),
              _buildQuickActions(),
              const SizedBox(height: AppSpacing.xl),
              _buildRecentSales(),
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final now = DateTime.now();
    String greeting = 'Good morning';
    if (now.hour >= 12 && now.hour < 17) greeting = 'Good afternoon';
    if (now.hour >= 17) greeting = 'Good evening';

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText(
              '$greeting!',
              variant: AppTextVariant.bodyMedium,
              color: AppColors.textSecondary,
            ),
            AppText(
              'EasySell Dashboard',
              variant: AppTextVariant.headlineSmall,
              fontWeight: FontWeight.bold,
            ),
          ],
        ),
        CircleAvatar(
          radius: 24,
          backgroundColor: AppColors.primary.withOpacity(0.1),
          child: const Icon(Icons.person_rounded, color: AppColors.primary),
        ),
      ],
    );
  }

  Widget _buildQuickStats() {
    final transactionsAsync = ref.watch(transactionsProvider);
    final statsAsync = ref.watch(productStatsProvider);

    return Row(
      children: [
        Expanded(
          child: transactionsAsync.when(
            data: (txns) {
              final today = DateTime.now();
              final todayCompleted = txns.where(
                (t) =>
                    t.createdAt.day == today.day &&
                    t.createdAt.month == today.month &&
                    t.status == 'Completed',
              );

              final todayTotal = todayCompleted.fold(
                0.0,
                (sum, t) => sum + t.total,
              );
              final todayCount = todayCompleted.length;

              return _buildStatCard(
                'Today\'s Sales',
                'PKR ${todayTotal.toStringAsFixed(0)}',
                '$todayCount orders',
                Icons.payments_rounded,
                AppColors.success,
              );
            },
            loading: () => _buildStatShimmer(),
            error: (_, __) => const SizedBox.shrink(),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: statsAsync.when(
            data: (stats) => _buildStatCard(
              'Low Stock',
              stats.lowStock.toString(),
              'Items to refill',
              Icons.warning_amber_rounded,
              AppColors.warning,
            ),
            loading: () => _buildStatShimmer(),
            error: (_, __) => const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    String subtitle,
    IconData icon,
    Color color,
  ) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              AppText(
                title,
                variant: AppTextVariant.caption,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AppText(
            value,
            variant: AppTextVariant.headlineSmall,
            fontWeight: FontWeight.bold,
            color: color,
          ),
          AppText(
            subtitle,
            variant: AppTextVariant.overline,
            color: AppColors.textHint,
          ),
        ],
      ),
    );
  }

  Widget _buildStatShimmer() {
    return const AppShimmerContainer(
      width: double.infinity,
      height: 100,
      borderRadius: AppSpacing.radiusMd,
    );
  }

  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(
          'Quick Actions',
          variant: AppTextVariant.titleMedium,
          fontWeight: FontWeight.bold,
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            _buildActionButton(
              'New Sale',
              Icons.add_shopping_cart_rounded,
              AppColors.primary,
              () => setState(() => _currentIndex = 1),
            ),
            const SizedBox(width: AppSpacing.md),
            _buildActionButton(
              'Inventory',
              Icons.add_box_rounded,
              AppColors.secondary,
              () => setState(() => _currentIndex = 2),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionButton(
    String label,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            border: Border.all(color: AppColors.outline),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 32),
              const SizedBox(height: AppSpacing.sm),
              AppText(
                label,
                variant: AppTextVariant.bodyMedium,
                fontWeight: FontWeight.w600,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAnalyticsChart() {
    final transactionsAsync = ref.watch(transactionsProvider);

    return transactionsAsync.when(
      data: (transactions) {
        final now = DateTime.now();
        final last7Days = List.generate(7, (index) {
          final date = now.subtract(Duration(days: 6 - index));
          final dayStart = DateTime(date.year, date.month, date.day);
          final dayEnd = dayStart.add(Duration(days: 1));

          final dayTransactions = transactions
              .where(
                (t) =>
                    t.createdAt.isAfter(dayStart) &&
                    t.createdAt.isBefore(dayEnd) &&
                    t.status == 'Completed',
              )
              .toList();

          final dayTotal = dayTransactions.fold(0.0, (sum, t) => sum + t.total);

          return {
            'date': date,
            'total': dayTotal,
            'count': dayTransactions.length,
          };
        });

        final maxTotal = last7Days
            .map((d) => d['total'] as double)
            .reduce((a, b) => a > b ? a : b);

        return AppCard(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  AppText(
                    'Weekly Revenue',
                    variant: AppTextVariant.titleMedium,
                    fontWeight: FontWeight.bold,
                  ),
                  const Icon(
                    Icons.bar_chart_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              SizedBox(
                height: 180, // Increased height to prevent vertical overflow
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: last7Days.map((dayData) {
                    final heightFactor = maxTotal > 0
                        ? (dayData['total'] as double) / maxTotal
                        : 0.0;
                    final dayName = _getDayName(dayData['date'] as DateTime);
                    final total = dayData['total'] as double;

                    return Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (total > 0)
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: AppText(
                                '${total >= 1000 ? (total / 1000).toStringAsFixed(1) + 'k' : total.toStringAsFixed(0)}',
                                variant: AppTextVariant.overline,
                                color: AppColors.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          const SizedBox(height: 4),
                          Container(
                            height: 100 * heightFactor,
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  AppColors.primary,
                                  AppColors.primary.withOpacity(0.6),
                                ],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              ),
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(6),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          AppText(
                            dayName,
                            variant: AppTextVariant.caption,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.bold,
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        );
      },
      loading: () => const AppShimmerContainer(
        width: double.infinity,
        height: 250,
        borderRadius: AppSpacing.radiusLg,
      ),
      error: (error, stack) => Center(child: AppText('Error: $error')),
    );
  }

  Widget _buildRecentSales() {
    final transactionsAsync = ref.watch(transactionsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            AppText(
              'Recent Sales',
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
        transactionsAsync.when(
          data: (transactions) {
            final recent = transactions.take(3).toList();
            if (recent.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: AppText('No sales yet', color: AppColors.textHint),
                ),
              );
            }
            return Column(
              children: recent.map((t) => _buildTransactionTile(t)).toList(),
            );
          },
          loading: () => Column(
            children: List.generate(
              3,
              (_) => Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: AppShimmerContainer(
                  width: double.infinity,
                  height: 70,
                  borderRadius: AppSpacing.radiusMd,
                ),
              ),
            ),
          ),
          error: (e, _) => const Center(child: AppText('Error loading sales')),
        ),
      ],
    );
  }

  Widget _buildTransactionTile(Transaction t) {
    final isCompleted = t.status == 'Completed';
    final isRefunded = t.status == 'Refunded';

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: AppColors.outline),
      ),
      child: ListTile(
        onTap: () => context.push(AppRouter.transactionDetails, extra: t),
        leading: CircleAvatar(
          backgroundColor:
              (isCompleted
                      ? AppColors.success
                      : (isRefunded ? AppColors.error : AppColors.warning))
                  .withOpacity(0.1),
          child: Icon(
            isCompleted
                ? Icons.check_rounded
                : (isRefunded
                      ? Icons.assignment_return_rounded
                      : Icons.history_rounded),
            color: isCompleted
                ? AppColors.success
                : (isRefunded ? AppColors.error : AppColors.warning),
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
        trailing: AppText(
          '${isRefunded ? "-" : ""}PKR ${t.total.toStringAsFixed(2)}',
          variant: AppTextVariant.bodyMedium,
          fontWeight: FontWeight.bold,
          color: isRefunded ? AppColors.error : AppColors.primary,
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

  String _getDayName(DateTime date) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days[date.weekday - 1];
  }

  Widget _buildCurrentPage() {
    switch (_currentIndex) {
      case 0:
        return _buildHomePage();
      case 1:
        return const POSPage();
      case 2:
        return const InventoryPage();
      case 3:
        return const ReportsPage();
      case 4:
        return const AiAnalyticsPage();
      case 5:
        return const SettingsPage();
      default:
        return _buildHomePage();
    }
  }
}
