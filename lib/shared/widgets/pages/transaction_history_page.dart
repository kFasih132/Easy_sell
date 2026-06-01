import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/navigation/app_router.dart';
import '../../../core/services/transaction_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../features/pos/models/transaction.dart';
import '../atoms/app_card.dart';
import '../atoms/app_icon_button.dart';
import '../atoms/app_search_field.dart';
import '../atoms/app_shimmer.dart';
import '../atoms/app_text.dart';
import '../molecules/app_app_bar.dart';

class TransactionHistoryPage extends ConsumerStatefulWidget {
  final String? initialStatus;
  final String? initialDateFilter; // 'today', etc.

  const TransactionHistoryPage({
    super.key,
    this.initialStatus,
    this.initialDateFilter,
  });

  @override
  ConsumerState<TransactionHistoryPage> createState() =>
      _TransactionHistoryPageState();
}

class _TransactionHistoryPageState
    extends ConsumerState<TransactionHistoryPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  late String _selectedFilter;
  String _selectedSort = 'Newest';

  @override
  void initState() {
    super.initState();
    _selectedFilter = widget.initialStatus ?? 'All';
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    setState(() {});
  }

  void _onSearchChanged(String value) {
    setState(() {
      _searchQuery = value;
    });
  }

  void _onFilterChanged(String filter) {
    setState(() {
      _selectedFilter = filter;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppAppBar(
        titleWidget: Padding(
          padding: const EdgeInsets.only(left: AppSpacing.sm),
          child: AppText(
            'Transaction History',
            variant: AppTextVariant.titleLarge,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildSearchAndStatsSection(),
            Expanded(child: _buildTransactionsList()),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchAndStatsSection() {
    return Container(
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
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: AppSearchField(
                  controller: _searchController,
                  hint: 'Search transactions...',
                  onChanged: _onSearchChanged,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              AppIconButton(
                Icons.tune_rounded,
                onPressed: _showFilterDialog,
                tooltip: 'Filter & Sort',
                variant: AppIconButtonVariant.secondary,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionsList() {
    final allTransactionsAsync = ref.watch(transactionsProvider);

    return allTransactionsAsync.when(
      data: (allTransactions) {
        if (allTransactions.isEmpty) {
          return _buildEmptyState(_searchQuery.isNotEmpty);
        }

        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);

        // Apply filters
        var filtered = allTransactions.where((transaction) {
          // Search filter
          final searchLower = _searchQuery.toLowerCase();
          final matchesSearch =
              _searchQuery.isEmpty ||
              transaction.id.toLowerCase().contains(searchLower) ||
              transaction.items.any(
                (item) => item.name.toLowerCase().contains(searchLower),
              ) ||
              transaction.paymentMethod.toLowerCase().contains(searchLower);

          // Status filter
          final matchesStatus =
              _selectedFilter == 'All' || transaction.status == _selectedFilter;

          // Date filter (if passed from Reports)
          bool matchesDate = true;
          if (widget.initialDateFilter == 'today') {
            matchesDate = transaction.createdAt.isAfter(today);
          }

          return matchesSearch && matchesStatus && matchesDate;
        }).toList();

        // Apply sorting
        switch (_selectedSort) {
          case 'Newest':
            filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
            break;
          case 'Oldest':
            filtered.sort((a, b) => a.createdAt.compareTo(b.createdAt));
            break;
          case 'Highest Amount':
            filtered.sort((a, b) => b.total.compareTo(a.total));
            break;
          case 'Lowest Amount':
            filtered.sort((a, b) => a.total.compareTo(b.total));
            break;
        }

        if (filtered.isEmpty) {
          return _buildEmptyState(true);
        }

        return RefreshIndicator(
          onRefresh: _loadInitialData,
          child: ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.lg),
            itemCount: filtered.length,
            itemBuilder: (context, index) {
              return _buildTransactionCard(filtered[index]);
            },
          ),
        );
      },
      loading: () => _buildLoadingMoreShimmer(),
      error: (e, __) =>
          Center(child: AppText('Error: $e', color: AppColors.error)),
    );
  }

  Widget _buildTransactionCard(Transaction transaction) {
    final isRefunded = transaction.status == 'Refunded';
    final statusColor = isRefunded ? Colors.red : AppColors.success;

    return AppCard(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: () =>
            context.push(AppRouter.transactionDetails, extra: transaction),
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          'Order #${transaction.id.split('-').last}',
                          variant: AppTextVariant.titleMedium,
                          fontWeight: FontWeight.bold,
                        ),
                        AppText(
                          _formatDateTime(transaction.createdAt),
                          variant: AppTextVariant.caption,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                  ),
                  _buildStatusBadge(transaction.status, statusColor),
                ],
              ),
              const Divider(height: AppSpacing.xl),
              ...transaction.items.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      AppText(
                        '${item.quantity}x ${item.name}',
                        variant: AppTextVariant.bodySmall,
                      ),
                      AppText(
                        'PKR ${item.subtotal.toStringAsFixed(0)}',
                        variant: AppTextVariant.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
              const Divider(height: AppSpacing.xl),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        '${isRefunded ? "-" : ""}${transaction.total.toStringAsFixed(2)}',
                        variant: AppTextVariant.titleLarge,
                        fontWeight: FontWeight.bold,
                        color: isRefunded ? Colors.red : AppColors.primary,
                      ),
                      AppText(
                        transaction.paymentMethod.toUpperCase(),
                        variant: AppTextVariant.overline,
                        color: AppColors.textHint,
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      AppIconButton(
                        Icons.copy_rounded,
                        onPressed: () => _copyTransactionNumber(transaction),
                        tooltip: 'Copy ID',
                        variant: AppIconButtonVariant.ghost,
                        size: AppIconButtonSize.small,
                      ),
                      if (!isRefunded)
                        AppIconButton(
                          Icons.undo_rounded,
                          onPressed: () => _processRefund(transaction),
                          tooltip: 'Refund',
                          variant: AppIconButtonVariant.ghost,
                          size: AppIconButtonSize.small,
                        ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: AppText(
        status,
        variant: AppTextVariant.caption,
        color: color,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildEmptyState(bool isFiltered) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isFiltered ? Icons.search_off_rounded : Icons.receipt_long_rounded,
            size: 64,
            color: AppColors.textHint.withOpacity(0.5),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppText(
            isFiltered ? 'No matches found' : 'No transactions yet',
            variant: AppTextVariant.titleMedium,
            fontWeight: FontWeight.bold,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppText(
            isFiltered
                ? 'Try adjusting your search or filters'
                : 'Your sales history will appear here',
            variant: AppTextVariant.bodyMedium,
            color: AppColors.textSecondary,
          ),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime date) {
    final now = DateTime.now();
    if (date.day == now.day &&
        date.month == now.month &&
        date.year == now.year) {
      return 'Today, ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    }
    return '${date.day}/${date.month}/${date.year}';
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          ),
          title: AppText(
            'Filter & Sort',
            variant: AppTextVariant.titleLarge,
            fontWeight: FontWeight.bold,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(
                'Status',
                variant: AppTextVariant.bodyMedium,
                fontWeight: FontWeight.bold,
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: 8,
                children: ['All', 'Completed', 'Refunded'].map((status) {
                  final isSelected = _selectedFilter == status;
                  return ChoiceChip(
                    label: Text(status),
                    selected: isSelected,
                    onSelected: (selected) {
                      _onFilterChanged(status);
                      setDialogState(() {});
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppText(
                'Sort By',
                variant: AppTextVariant.bodyMedium,
                fontWeight: FontWeight.bold,
              ),
              const SizedBox(height: AppSpacing.sm),
              DropdownButtonFormField<String>(
                value: _selectedSort,
                decoration: const InputDecoration(border: OutlineInputBorder()),
                items: ['Newest', 'Oldest', 'Highest Amount', 'Lowest Amount']
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (val) {
                  setState(() => _selectedSort = val!);
                  setDialogState(() {});
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
  }

  void _copyTransactionNumber(Transaction transaction) async {
    await Clipboard.setData(ClipboardData(text: transaction.id));
    _showSnackBar('Transaction ID copied');
  }

  void _processRefund(Transaction transaction) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Refund'),
        content: Text(
          'Refund \$${transaction.total.toStringAsFixed(2)} for Order #${transaction.id.split('-').last}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              try {
                await ref
                    .read(transactionServiceProvider)
                    .updateTransactionStatus(transaction.id, 'Refunded');
                _showSnackBar('Refunded successfully');
              } catch (e) {
                _showSnackBar('Error: $e');
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Confirm', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  Widget _buildLoadingMoreShimmer() {
    return ListView.builder(
      padding: const EdgeInsets.all(AppSpacing.lg),
      itemCount: 4,
      itemBuilder: (_, __) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
        child: AppShimmerContainer(
          height: 180,
          width: 320,
          borderRadius: AppSpacing.radiusMd,
        ),
      ),
    );
  }
}
