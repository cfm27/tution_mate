import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart'
    show AppDatabase;
import '../../onboarding/presentation/providers.dart';
import '../data/report_repository.dart';
import '../domain/report_entities.dart';

/// Provider for report repository.
final reportRepositoryProvider = Provider<ReportRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return ReportRepository(db);
});

/// Dashboard summary provider.
final dashboardSummaryProvider = FutureProvider<DashboardSummary>((ref) async {
  final repo = ref.watch(reportRepositoryProvider);
  return repo.getDashboardSummary();
});

/// Overdue students provider.
final overdueStudentsProvider = FutureProvider<List<OverdueStudent>>((ref) async {
  final repo = ref.watch(reportRepositoryProvider);
  return repo.getOverdueStudents(limit: 5);
});

/// Today's classes provider.
final todayClassesProvider = FutureProvider<List<TodayClass>>((ref) async {
  final repo = ref.watch(reportRepositoryProvider);
  return repo.getTodayClasses();
});

/// Recent payments provider.
final recentPaymentsProvider = FutureProvider<List<RecentPayment>>((ref) async {
  final repo = ref.watch(reportRepositoryProvider);
  return repo.getRecentPayments(limit: 10);
});

/// Monthly income (6 months) provider.
final monthlyIncomeProvider = FutureProvider<List<MonthlyIncome>>((ref) async {
  final repo = ref.watch(reportRepositoryProvider);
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
  final repo = ref.watch(reportRepositoryProvider);
  return repo.getMonthlyCollectionReport(range);
});

/// Outstanding dues aging provider.
final outstandingDuesAgingProvider = FutureProvider<List<AgingBucket>>((ref) async {
  final repo = ref.watch(reportRepositoryProvider);
  return repo.getOutstandingDuesAging();
});

/// Batch income report provider.
final batchIncomeReportProvider =
    FutureProvider.family<List<BatchIncomeSummary>, ReportDateRange>((ref, range) {
  final repo = ref.watch(reportRepositoryProvider);
  return repo.getBatchIncomeReport(range);
});

/// Payment method breakdown provider.
final paymentMethodBreakdownProvider =
    FutureProvider.family<List<PaymentMethodBreakdown>, ReportDateRange>((ref, range) {
  final repo = ref.watch(reportRepositoryProvider);
  return repo.getPaymentMethodBreakdown(range);
});

/// Student statement provider.
final studentStatementProvider =
    FutureProvider.family<StudentStatement, ({String studentId, ReportDateRange range})>(
  (ref, params) async {
    final repo = ref.watch(reportRepositoryProvider);
    return repo.getStudentStatement(params.studentId, params.range);
  },
);

/// Annual summary provider.
final annualSummaryProvider = FutureProvider.family<AnnualSummary, int>((ref, year) {
  final repo = ref.watch(reportRepositoryProvider);
  return repo.getAnnualSummary(year);
});

/// Expense breakdown provider.
final expenseBreakdownProvider =
    FutureProvider.family<List<ExpenseSummary>, ReportDateRange>((ref, range) {
  final repo = ref.watch(reportRepositoryProvider);
  return repo.getExpenseBreakdown(range);
});

/// Profit summary provider.
final profitSummaryProvider =
    FutureProvider.family<ProfitSummary, ReportDateRange>((ref, range) {
  final repo = ref.watch(reportRepositoryProvider);
  return repo.getProfitSummary(range);
});
