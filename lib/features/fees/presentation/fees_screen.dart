import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/ui/components.dart';
import '../../students/domain/student_entity.dart';
import '../domain/fee_entities.dart';
import '../domain/fee_engine.dart'
    show FeeEngine, FeeStatus;
import 'fee_providers.dart';
import 'record_payment_sheet.dart';

/// Fees tab: month selector, summary card, segmented tabs (Due/Partial/Paid/All).
class FeesScreen extends ConsumerStatefulWidget {
  const FeesScreen({super.key});

  @override
  ConsumerState<FeesScreen> createState() => _FeesScreenState();
}

class _FeesScreenState extends ConsumerState<FeesScreen> {
  final _pageController = PageController();

  @override
  void initState() {
    super.initState();
    _showCoachMark();
  }

  Future<void> _showCoachMark() async {
    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    if (!CoachMarkController.hasSeen('fees_first_visit')) {
      await showCoachMark(
        context,
        key: 'fees_first_visit',
        message: 'Welcome to Fees! Here you can track monthly collections, see overdue students, and record payments. Swipe left/right to change months.',
        targetKey: GlobalKey(),
      );
    }
  }

  final _pageController = PageController();

  void _changePeriod(int offset) {
    final current = ref.read(selectedPeriodProvider);
    final parts = current.split('-');
    var year = int.parse(parts[0]);
    var month = int.parse(parts[1]) + offset;
    if (month < 1) {
      month = 12;
      year--;
    } else if (month > 12) {
      month = 1;
      year++;
    }
    final newPeriod = '$year-${month.toString().padLeft(2, '0')}';
    ref.read(selectedPeriodProvider.notifier).state = newPeriod;
  }

  @override
  Widget build(BuildContext context) {
    final period = ref.watch(selectedPeriodProvider);
    final summary = ref.watch(periodSummaryProvider);
    final filter = ref.watch(feeTabFilterProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Fees'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              // TODO: Implement search
            },
            tooltip: 'Search',
          ),
        ],
      ),
      body: Column(
        children: [
          // Month selector
          _MonthSelector(
            period: period,
            onPrevious: () => _changePeriod(-1),
            onNext: () => _changePeriod(1),
          ),

          // Summary card with progress ring
          _SummaryCard(summary: summary),

          const SizedBox(height: AppSpacing.md),

          // Segmented tabs
          _SegmentedTabs(
            selected: filter,
            onChanged: (v) =>
                ref.read(feeTabFilterProvider.notifier).state = v,
            counts: {
              'due': summary.dueCount,
              'partial': summary.partialCount,
              'paid': summary.paidCount,
              'all': summary.totalCount,
            },
          ),

          const SizedBox(height: AppSpacing.md),

          // Invoice list
          Expanded(
            child: _InvoiceList(filter: filter),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (_) => const RecordPaymentSheet(),
          );
        },
        label: const Text('Record Payment'),
        icon: const Icon(Icons.payment),
      ),
    );
  }
}

/// Month selector with prev/next arrows.
class _MonthSelector extends StatelessWidget {
  const _MonthSelector({
    required this.period,
    required this.onPrevious,
    required this.onNext,
  });

  final String period;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, AppSpacing.sm),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            onPressed: onPrevious,
            tooltip: 'Previous month',
          ),
          GestureDetector(
            onTap: () async {
              // TODO: show month picker
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadii.button),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    FeeEngine.formatPeriod(period),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  const Icon(Icons.arrow_drop_down, size: 20),
                ],
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: onNext,
            tooltip: 'Next month',
          ),
        ],
      ),
    );
  }
}

/// Summary card with circular progress ring.
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.summary});

  final PeriodSummary summary;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        children: [
          // Progress ring
          SizedBox(
            width: 90,
            height: 90,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 90,
                  height: 90,
                  child: CircularProgressIndicator(
                    value: summary.collectionRate,
                    strokeWidth: 8,
                    backgroundColor: AppColors.border,
                    color: AppColors.success,
                  ),
                ),
                Text(
                  '${(summary.collectionRate * 100).toStringAsFixed(0)}%',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Text(
                  'Collected',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.mutedText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.lg),

          // Stats
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _StatRow(
                  label: 'Expected',
                  value: '৳${summary.expected.toStringAsFixed(0)}',
                  color: AppColors.text,
                ),
                const SizedBox(height: AppSpacing.sm),
                _StatRow(
                  label: 'Collected',
                  value: '৳${summary.collected.toStringAsFixed(0)}',
                  color: AppColors.success,
                ),
                const SizedBox(height: AppSpacing.sm),
                _StatRow(
                  label: 'Pending',
                  value: '৳${summary.pending.toStringAsFixed(0)}',
                  color: AppColors.danger,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: AppColors.mutedText, fontSize: 14)),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}

/// Segmented tabs: Due | Partial | Paid | All.
class _SegmentedTabs extends StatelessWidget {
  const _SegmentedTabs({
    required this.selected,
    required this.onChanged,
    required this.counts,
  });

  final String selected;
  final ValueChanged<String> onChanged;
  final Map<String, int> counts;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.button),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          _Tab(
            label: 'Due',
            value: 'due',
            selected: selected == 'due',
            count: counts['due'] ?? 0,
            color: AppColors.danger,
            onTap: () => onChanged('due'),
          ),
          _Tab(
            label: 'Partial',
            value: 'partial',
            selected: selected == 'partial',
            count: counts['partial'] ?? 0,
            color: AppColors.warning,
            onTap: () => onChanged('partial'),
          ),
          _Tab(
            label: 'Paid',
            value: 'paid',
            selected: selected == 'paid',
            count: counts['paid'] ?? 0,
            color: AppColors.success,
            onTap: () => onChanged('paid'),
          ),
          _Tab(
            label: 'All',
            value: 'all',
            selected: selected == 'all',
            count: counts['all'] ?? 0,
            color: AppColors.primary,
            onTap: () => onChanged('all'),
          ),
        ],
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.label,
    required this.value,
    required this.selected,
    required this.count,
    required this.color,
    required this.onTap,
  });

  final String label;
  final String value;
  final bool selected;
  final int count;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.input),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          decoration: BoxDecoration(
            color: selected ? color.withValues(alpha: 0.12) : null,
            borderRadius: BorderRadius.circular(AppRadii.input),
          ),
          child: Column(
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? color : AppColors.mutedText,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '$count',
                style: TextStyle(
                  fontSize: 11,
                  color: selected ? color : AppColors.mutedText,
                ),
              ),
            ],
          ),
        ),
      );
    }
  }
}

/// Invoice list filtered by tab with pagination.
class _InvoiceList extends ConsumerStatefulWidget {
  const _InvoiceList({required this.filter});

  final String filter;

  @override
  ConsumerState<_InvoiceList> createState() => _InvoiceListState();
}

class _InvoiceListState extends ConsumerState<_InvoiceList> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(invoicePaginationProvider.notifier).nextPage();
    }
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(feeTabFilterProvider);
    final period = ref.watch(selectedPeriodProvider);
    final pagination = ref.watch(invoicePaginationProvider);

    return FutureBuilder<PaginatedInvoicesResult>(
      future: ref.read(paginatedInvoicesProvider((
        period: period,
        page: pagination.page,
        pageSize: pagination.pageSize,
        filter: filter,
      )).future),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            pagination.page == 0) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        final result = snapshot.data;
        if (result == null) {
          return const Center(child: CircularProgressIndicator());
        }

        final invoices = result.items;
        final hasMore = result.hasMore;
        final isLoading = ref.watch(invoicePaginationProvider).isLoading;

        if (invoices.isEmpty && pagination.page == 0) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  filter == 'due'
                      ? Icons.check_circle
                      : filter == 'partial'
                          ? Icons.timelapse
                          : filter == 'paid'
                              ? Icons.receipt_long
                              : Icons.receipt,
                  size: 64,
                  color: AppColors.mutedText,
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  filter == 'due'
                      ? 'All caught up!'
                      : 'No $filter invoices',
                  style: Theme.of(context).textTheme.titleLarge),
              ],
            ),
          );
        }

        return ListView.builder(
          controller: _scrollController,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          itemCount: invoices.length + (hasMore ? 1 : 0),
          itemBuilder: (context, i) {
            if (i == invoices.length) {
              return Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Center(
                  child: isLoading
                      ? const CircularProgressIndicator()
                      : TextButton(
                          onPressed: () =>
                              ref.read(invoicePaginationProvider.notifier).nextPage(),
                          child: const Text('Load more'),
                        ),
                );
              },
            );
            final invoice = invoices[i];
            return _InvoiceRow(invoice: invoice);
          },
        );
      },
    );
  }
}

/// Individual invoice row.
class _InvoiceRow extends StatelessWidget {
  const _InvoiceRow({required this.invoice});

  final Invoice invoice;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final overdueDays = now.difference(invoice.dueDate).inDays;
    final isOverdue = overdueDays > 0 &&
        invoice.status != FeeStatus.paid &&
        !invoice.isVoided &&
        !invoice.isWaived;

    return AppCard(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _statusColor(invoice.status).withValues(alpha: 0.1),
          child: Icon(
            _statusIcon(invoice.status),
            color: _statusColor(invoice.status),
          ),
        ),
        title: Text(
          invoice.title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Due: ${DateFormat('dd MMM yyyy').format(invoice.dueDate)}',
              style: TextStyle(color: AppColors.mutedText, fontSize: 12),
            ),
            if (isOverdue)
              Container(
                margin: const EdgeInsets.only(top: AppSpacing.xs),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.danger.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  '$overdueDays days overdue',
                  style: TextStyle(
                    color: AppColors.danger,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '৳${invoice.total.toStringAsFixed(0)}',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            _StatusChip(status: invoice.status),
          ],
        ),
        onTap: () => context.go('/fees/invoice/${invoice.id}'),
      ),
    );
  }

  Color _statusColor(FeeStatus status) {
    switch (status) {
      case FeeStatus.paid:
        return AppColors.success;
      case FeeStatus.partial:
        return AppColors.warning;
      case FeeStatus.unpaid:
        return AppColors.danger;
      case FeeStatus.waived:
        return AppColors.mutedText;
      case FeeStatus.voided:
        return AppColors.mutedText;
    }
  }

  IconData _statusIcon(FeeStatus status) {
    switch (status) {
      case FeeStatus.paid:
        return Icons.check_circle;
      case FeeStatus.partial:
        return Icons.timelapse;
      case FeeStatus.unpaid:
        return Icons.error;
      case FeeStatus.waived:
        return Icons.money_off;
      case FeeStatus.voided:
        return Icons.cancel;
    }
  }
}

/// Status chip.
class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final FeeStatus status;

  @override
  Widget build(BuildContext context) {
    final data = _chipData(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
      decoration: BoxDecoration(
        color: data.color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppRadii.button),
      ),
      child: Text(
        data.label,
        style: TextStyle(
          color: data.color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  _ChipData _chipData(FeeStatus status) {
    switch (status) {
      case FeeStatus.paid:
        return const _ChipData('Paid', AppColors.success);
      case FeeStatus.partial:
        return const _ChipData('Partial', AppColors.warning);
      case FeeStatus.unpaid:
        return const _ChipData('Due', AppColors.danger);
      case FeeStatus.waived:
        return const _ChipData('Waived', AppColors.mutedText);
      case FeeStatus.voided:
        return const _ChipData('Voided', AppColors.mutedText);
    }
  }
}

class _ChipData {
  const _ChipData(this.label, this.color);
  final String label;
  final Color color;
}
