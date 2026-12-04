import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart'
    show AppDatabase;
import '../../onboarding/presentation/providers.dart';
import '../data/fee_repository.dart'
    show FeeRepository;
import '../domain/fee_entities.dart'
    show Invoice, FeeStatus, PeriodSummary;

/// Provider for the fee engine.
final feeEngineProvider = Provider<FeeEngine>((ref) {
  return FeeEngine();
});

/// Provider for fee repository.
final feeRepositoryProvider = Provider<FeeRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return FeeRepository(db);
});

/// Currently selected period month (YYYY-MM) for the fees tab.
final selectedPeriodProvider = StateProvider<String>((ref) {
  final now = DateTime.now();
  return '${now.year}-${now.month.toString().padLeft(2, '0')}';
});

/// Segmented tab filter for fees: due | partial | paid | all
final feeTabFilterProvider = StateProvider<String>((ref) => 'due');

/// Pagination state for invoices list.
class InvoicePaginationState {
  const InvoicePaginationState({
    this.page = 0,
    this.pageSize = 20,
    this.hasMore = true,
    this.isLoading = false,
  });

  final int page;
  final int pageSize;
  final bool hasMore;
  final bool isLoading;

  InvoicePaginationState copyWith({
    int? page,
    int? pageSize,
    bool? hasMore,
    bool? isLoading,
  }) {
    return InvoicePaginationState(
      page: page ?? this.page,
      pageSize: pageSize ?? this.pageSize,
      hasMore: hasMore ?? this.hasMore,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

/// Provider for invoice pagination state.
final invoicePaginationProvider =
    StateNotifierProvider<InvoicePaginationNotifier, InvoicePaginationState>(
  (ref) => InvoicePaginationNotifier(),
);

class InvoicePaginationNotifier extends StateNotifier<InvoicePaginationState> {
  InvoicePaginationNotifier() : super(const InvoicePaginationState());

  void nextPage() {
    if (!state.hasMore || state.isLoading) return;
    state = state.copyWith(page: state.page + 1, isLoading: true);
  }

  void reset() {
    state = const InvoicePaginationState();
  }

  void setHasMore(bool hasMore) {
    state = state.copyWith(hasMore: hasMore);
  }

  void setLoading(bool loading) {
    state = state.copyWith(isLoading: loading);
  }
}

/// Paginated invoices for the selected period.
final paginatedInvoicesProvider = FutureProvider.family<
    PaginatedInvoicesResult,
    ({String period, int page, int pageSize, String filter})>((ref, params) async {
  final repo = ref.watch(feeRepositoryProvider);
  final filter = params.filter;

  // Get total count first
  final allInvoices = await repo.getInvoicesForPeriod(params.period);
  
  // Apply filter
  var filtered = allInvoices.where((inv) {
    if (inv.isVoided || inv.isWaived) return false;
    switch (filter) {
      case 'due':
        return inv.status == InvoiceStatus.unpaid;
      case 'partial':
        return inv.status == InvoiceStatus.partial;
      case 'paid':
        return inv.status == InvoiceStatus.paid;
      default:
        return true;
    }
  }).toList();

  // Sort by due date
  filtered.sort((a, b) => a.dueDate.compareTo(b.dueDate));

  final start = params.page * params.pageSize;
  final end = (start + params.pageSize).clamp(0, filtered.length);
  final pageItems = filtered.sublist(start, end);
  final hasMore = end < filtered.length;

  return PaginatedInvoicesResult(
    items: pageItems,
    hasMore: hasMore,
    totalCount: filtered.length,
  );
});

/// Result of paginated invoices query.
class PaginatedInvoicesResult {
  const PaginatedInvoicesResult({
    required this.items,
    required this.hasMore,
    required this.totalCount,
  });

  final List<Invoice> items;
  final bool hasMore;
  final int totalCount;
}

/// Watch invoices for the selected period with pagination.
final periodInvoicesProvider = FutureProvider<List<Invoice>>((ref) {
  final period = ref.watch(selectedPeriodProvider);
  final pagination = ref.watch(invoicePaginationProvider);
  final filter = ref.watch(feeTabFilterProvider);

  // For backward compatibility, return all invoices for the period
  // The paginated version is used by the paginated list view
  final repo = ref.watch(feeRepositoryProvider);
  return repo.getInvoicesForPeriod(period);
});

/// Summary stats for the selected period.
final periodSummaryProvider = Provider<PeriodSummary>((ref) {
  final invoicesAsync = ref.watch(periodInvoicesProvider);
  final invoices = invoicesAsync.value ?? [];

  double expected = 0;
  double collected = 0;
  double pending = 0;
  int dueCount = 0;
  int partialCount = 0;
  int paidCount = 0;

  for (final inv in invoices) {
    if (inv.isVoided || inv.isWaived) continue;
    expected += inv.total;
    switch (inv.status) {
      case InvoiceStatus.paid:
        collected += inv.total;
        paidCount++;
        break;
      case InvoiceStatus.partial:
        partialCount++;
        // collected portion not tracked per-invoice here; use repo in real impl
        break;
      case InvoiceStatus.unpaid:
        pending += inv.total;
        dueCount++;
        break;
      default:
        break;
    }
  }

  final collectionRate = expected > 0 ? collected / expected : 0.0;

  return PeriodSummary(
    expected: expected,
    collected: collected,
    pending: pending,
    collectionRate: collectionRate,
    dueCount: dueCount,
    partialCount: partialCount,
    paidCount: paidCount,
    totalCount: invoices.length,
  );
});

/// Overdue students provider.
final overdueStudentsProvider = FutureProvider<List<OverdueStudent>>((ref) async {
  final repo = ref.watch(feeRepositoryProvider);
  return repo.getOverdueStudents(limit: 5);
});

/// Today's classes provider.
final todayClassesProvider = FutureProvider<List<TodayClass>>((ref) async {
  final repo = ref.watch(feeRepositoryProvider);
  return repo.getTodayClasses();
});

/// Recent payments provider.
final recentPaymentsProvider = FutureProvider<List<RecentPayment>>((ref) async {
  final repo = ref.watch(feeRepositoryProvider);
  return repo.getRecentPayments(limit: 10);
});

/// Monthly income (6 months) provider.
final monthlyIncomeProvider = FutureProvider<List<MonthlyIncome>>((ref) async {
  final repo = ref.watch(feeRepositoryProvider);
  return repo.getMonthlyIncome(months: 6);
});

/// Report date range state.
final reportDateRangeProvider = StateProvider<ReportDateRange>((ref) {
  final now = DateTime.now();
  final start = DateTime(now.year, now.month - 5, 1); // 6 months ago
  final end = DateTime(now.year, now.month, now.day);
  return ReportDateRange(start: start, end: end);
});

/// Monthly collection report provider.
final monthlyCollectionReportProvider =
    FutureProvider.family<List<MonthlyIncome>, ReportDateRange>((ref, range) {
  final repo = ref.watch(feeRepositoryProvider);
  return repo.getMonthlyCollectionReport(range);
});

/// Outstanding dues aging provider.
final outstandingDuesAgingProvider = FutureProvider<List<AgingBucket>>((ref) async {
  final repo = ref.watch(feeRepositoryProvider);
  return repo.getOutstandingDuesAging();
});

/// Batch income report provider.
final batchIncomeReportProvider =
    FutureProvider.family<List<BatchIncomeSummary>, ReportDateRange>((ref, range) {
  final repo = ref.watch(feeRepositoryProvider);
  return repo.getBatchIncomeReport(range);
});

/// Payment method breakdown provider.
final paymentMethodBreakdownProvider =
    FutureProvider.family<List<PaymentMethodBreakdown>, ReportDateRange>((ref, range) {
  final repo = ref.watch(feeRepositoryProvider);
  return repo.getPaymentMethodBreakdown(range);
});

/// Student statement provider.
final studentStatementProvider =
    FutureProvider.family<StudentStatement, ({String studentId, ReportDateRange range})>(
  (ref, params) async {
    final repo = ref.watch(feeRepositoryProvider);
    return repo.getStudentStatement(params.studentId, params.range);
  },
);

/// Annual summary provider.
final annualSummaryProvider = FutureProvider.family<AnnualSummary, int>((ref, year) {
  final repo = ref.watch(feeRepositoryProvider);
  return repo.getAnnualSummary(year);
});

/// Expense breakdown provider.
final expenseBreakdownProvider =
    FutureProvider.family<List<ExpenseSummary>, ReportDateRange>((ref, range) {
  final repo = ref.watch(feeRepositoryProvider);
  return repo.getExpenseBreakdown(range);
}

/// Profit summary provider.
final profitSummaryProvider =
    FutureProvider.family<ProfitSummary, ReportDateRange>((ref, range) {
  final repo = ref.watch(feeRepositoryProvider);
  return repo.getProfitSummary(range);
});
