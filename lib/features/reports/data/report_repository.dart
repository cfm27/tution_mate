import 'package:drift/drift.dart';
import 'package:intl/intl.dart';

import '../../../core/database/app_database.dart';
import '../domain/report_entities.dart';

/// Repository for all report aggregations and queries.
class ReportRepository {
  ReportRepository(this._db);

  final AppDatabase _db;

  // ── Dashboard Summary ────────────────────────────────────────────

  Future<DashboardSummary> getDashboardSummary() async {
    final now = DateTime.now();
    final currentMonth = '${now.year}-${now.month.toString().padLeft(2, '0')}';

    // Expected = sum of non-voided invoices for current month
    final expectedResult = await _db.select(_db.invoices)
      ..where((i) =>
          i.periodMonth.equals(currentMonth) &
          i.status.notEquals('voided'))
      ..addColumns([_db.invoices.total.sum()]);
    final expected = expectedResult.isNotEmpty
        ? (expectedResult.first.read(_db.invoices.total.sum()) ?? 0.0)
        : 0.0;

    // Collected = sum of payments for current month invoices
    final collectedResult = await _db.customSelect(
      'SELECT COALESCE(SUM(p.amount), 0) as total '
      'FROM payments p '
      'JOIN invoices i ON p.invoice_id = i.id '
      'WHERE i.period_month = ? AND p.status = ?',
      variables: [Variable<String>(currentMonth), Variable<String>('normal')],
    ).getSingle();
    final collected = collectedResult.read<double>('total') ?? 0.0;

    // Pending = expected - collected
    final pending = expected - collected;
    final collectionRate = expected > 0 ? collected / expected : 0.0;

    // Overdue students count
    final overdueInvoices = await (_db.select(_db.invoices)
          ..where((i) =>
              i.periodMonth.equals(currentMonth) &
              i.status.notEquals('paid') &
              i.status.notEquals('voided') &
              i.status.notEquals('waived') &
              i.dueDate.isSmallerThanValue(now)))
        .get();
    final overdueCount = overdueInvoices.length;

    // Today's classes count
    final today = DateTime(now.year, now.month, now.day);
    final todayWeekday = DateFormat('EEEE').format(now);
    final todayClasses = await (_db.select(_db.batches)
          ..where((b) =>
              b.isActive.equals(true) &
              b.scheduleDays.like('%$todayWeekday%')))
        .get();
    final todayClassesCount = todayClasses.length;

    // Today's attendance taken
    int todayAttendanceTaken = 0;
    for (final batch in todayClasses) {
      final attendance = await (_db.select(_db.attendances)
            ..where((a) =>
                a.batchId.equals(batch.id) & a.date.equals(today)))
          .get();
      if (attendance.isNotEmpty) todayAttendanceTaken++;
    }

    // Recent payments sum (last 7 days)
    final weekAgo = now.subtract(const Duration(days: 7));
    final recentPaymentsResult = await _db.customSelect(
      'SELECT COALESCE(SUM(amount), 0) as total '
      'FROM payments '
      'WHERE paid_on >= ? AND status = ?',
      variables: [Variable<DateTime>(weekAgo), Variable<String>('normal')],
    ).getSingle();
    final recentPaymentsSum = recentPaymentsResult.read<double>('total') ?? 0.0;

    return DashboardSummary(
      expected: expected,
      collected: collected,
      pending: pending,
      collectionRate: collectionRate,
      overdueCount: overdueCount,
      todayClassesCount: todayClassesCount,
      todayAttendanceTaken: todayAttendanceTaken,
      recentPaymentsSum: recentPaymentsSum,
    );
  }

  // ── Overdue Students ────────────────────────────────────────────

  Future<List<OverdueStudent>> getOverdueStudents({int limit = 5}) async {
    final now = DateTime.now();
    final currentMonth = '${now.year}-${now.month.toString().padLeft(2, '0')}';

    // Get overdue invoices with student info
    final query = '''
      SELECT 
        i.id as invoice_id,
        i.student_id,
        s.name as student_name,
        s.guardian_name,
        s.guardian_phone,
        b.name as batch_name,
        i.total as amount_due,
        i.due_date,
        (
          SELECT MAX(sent_at) 
          FROM reminders_log r 
          WHERE r.student_id = s.id AND r.invoice_id = i.id
        ) as last_reminded_at
      FROM invoices i
      JOIN students s ON i.student_id = s.id
      LEFT JOIN student_batches sb ON sb.student_id = s.id
      LEFT JOIN batches b ON b.id = sb.batch_id
      WHERE i.period_month = ?
        AND i.status NOT IN ('paid', 'voided', 'waived')
        AND i.due_date < ?
        AND s.is_deleted = 0
      ORDER BY i.due_date ASC
      LIMIT ?
    ''';

    final results = await _db.customSelect(query,
      variables: [
        Variable<String>(currentMonth),
        Variable<DateTime>(now),
        Variable<int>(limit),
      ],
    ).get();

    return results.map((row) {
      final dueDate = row.read<DateTime>('due_date');
      final overdueDays = now.difference(dueDate).inDays;
      final lastRemindedAt = row.read<DateTime?>('last_reminded_at');

      return OverdueStudent(
        studentId: row.read<String>('student_id'),
        studentName: row.read<String>('student_name'),
        guardianName: row.read<String?>('guardian_name') ?? '',
        guardianPhone: row.read<String?>('guardian_phone') ?? '',
        batchName: row.read<String?>('batch_name') ?? '',
        amountDue: row.read<double>('amount_due'),
        overdueDays: overdueDays,
        dueDate: dueDate,
        lastRemindedAt: lastRemindedAt,
      );
    }).toList();
  }

  // ── Today's Classes ──────────────────────────────────────────────

  Future<List<TodayClass>> getTodayClasses() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final todayWeekday = DateFormat('EEEE').format(now);

    final batches = await (_db.select(_db.batches)
          ..where((b) =>
              b.isActive.equals(true) &
              b.scheduleDays.like('%$todayWeekday%')))
        .get();

    final classes = <TodayClass>[];
    for (final batch in batches) {
      // Count students in batch
      final studentCountResult = await _db.customSelect(
        'SELECT COUNT(*) as count FROM student_batches WHERE batch_id = ?',
        variables: [Variable<String>(batch.id)],
      ).getSingle();
      final totalStudents = studentCountResult.read<int>('count') ?? 0;

      // Check if attendance already taken
      final attendance = await (_db.select(_db.attendances)
            ..where((a) =>
                a.batchId.equals(batch.id) & a.date.equals(today)))
          .get();

      final attendanceTaken = attendance.length;

      classes.add(TodayClass(
        batchId: batch.id,
        batchName: batch.name,
        subject: batch.subject ?? '',
        classLevel: batch.classLevel ?? '',
        startTime: batch.startTime ?? '',
        endTime: batch.endTime ?? '',
        totalStudents: totalStudents,
        attendanceTaken: attendanceTaken,
        isScheduled: true,
      ));
    }

    return classes;
  }

  // ── Recent Payments ──────────────────────────────────────────────

  Future<List<RecentPayment>> getRecentPayments({int limit = 10}) async {
    final query = '''
      SELECT 
        p.id,
        p.amount,
        p.method,
        p.paid_on,
        p.receipt_no,
        s.name as student_name,
        b.name as batch_name
      FROM payments p
      JOIN students s ON p.student_id = s.id
      LEFT JOIN invoices i ON p.invoice_id = i.id
      LEFT JOIN batches b ON i.student_id IN (
        SELECT student_id FROM student_batches WHERE batch_id = b.id
      )
      WHERE p.status = 'normal'
      ORDER BY p.paid_on DESC
      LIMIT ?
    ''';

    final results = await _db.customSelect(query,
      variables: [Variable<int>(limit)],
    ).get();

    return results.map((row) => RecentPayment(
      id: row.read<String>('id'),
      studentName: row.read<String>('student_name'),
      batchName: row.read<String?>('batch_name') ?? '',
      amount: row.read<double>('amount'),
      method: row.read<String>('method'),
      paidOn: row.read<DateTime>('paid_on'),
      receiptNo: row.read<String?>('receipt_no') ?? '',
    )).toList();
  }

  // ── Monthly Income (6 months) ────────────────────────────────────

  Future<List<MonthlyIncome>> getMonthlyIncome({int months = 6}) async {
    final now = DateTime.now();
    final results = <MonthlyIncome>[];

    for (int i = months - 1; i >= 0; i--) {
      final date = DateTime(now.year, now.month - i, 1);
      final period = '${date.year}-${date.month.toString().padLeft(2, '0')}';

      // Collected this month
      final collectedResult = await _db.customSelect(
        'SELECT COALESCE(SUM(p.amount), 0) as total '
        'FROM payments p '
        'JOIN invoices i ON p.invoice_id = i.id '
        'WHERE i.period_month = ? AND p.status = ?',
        variables: [Variable<String>(period), Variable<String>('normal')],
      ).getSingle();
      final collected = collectedResult.read<double>('total') ?? 0.0;

      // Expected this month
      final expectedResult = await _db.customSelect(
        'SELECT COALESCE(SUM(i.total), 0) as total '
        'FROM invoices i '
        'WHERE i.period_month = ? AND i.status != ?',
        variables: [Variable<String>(period), Variable<String>('voided')],
      ).getSingle();
      final expected = expectedResult.read<double>('total') ?? 0.0;

      // Invoice count
      final countResult = await _db.customSelect(
        'SELECT COUNT(*) as count FROM invoices WHERE period_month = ? AND status != ?',
        variables: [Variable<String>(period), Variable<String>('voided')],
      ).getSingle();
      final count = countResult.read<int>('count') ?? 0;

      results.add(MonthlyIncome(
        period: period,
        amount: collected,
        expected: expected,
        invoiceCount: count,
      ));
    }

    return results;
  }

  // ── Report Queries ──────────────────────────────────────────────

  /// Monthly collection report.
  Future<List<MonthlyIncome>> getMonthlyCollectionReport(
      ReportDateRange range) async {
    final results = <MonthlyIncome>[];
    var current = DateTime(range.start.year, range.start.month, 1);
    final end = DateTime(range.end.year, range.end.month, 1);

    while (!current.isAfter(end)) {
      final period = '${current.year}-${current.month.toString().padLeft(2, '0')}';

      final collectedResult = await _db.customSelect(
        'SELECT COALESCE(SUM(p.amount), 0) as total '
        'FROM payments p '
        'JOIN invoices i ON p.invoice_id = i.id '
        'WHERE i.period_month = ? AND p.status = ?',
        variables: [Variable<String>(period), Variable<String>('normal')],
      ).getSingle();
      final collected = collectedResult.read<double>('total') ?? 0.0;

      final expectedResult = await _db.customSelect(
        'SELECT COALESCE(SUM(i.total), 0) as total '
        'FROM invoices i '
        'WHERE i.period_month = ? AND i.status != ?',
        variables: [Variable<String>(period), Variable<String>('voided')],
      ).getSingle();
      final expected = expectedResult.read<double>('total') ?? 0.0;

      final countResult = await _db.customSelect(
        'SELECT COUNT(*) as count FROM invoices WHERE period_month = ? AND status != ?',
        variables: [Variable<String>(period), Variable<String>('voided')],
      ).getSingle();
      final count = countResult.read<int>('count') ?? 0;

      results.add(MonthlyIncome(
        period: period,
        amount: collected,
        expected: expected,
        invoiceCount: count,
      ));

      current = DateTime(current.year, current.month + 1, 1);
    }

    return results;
  }

  /// Outstanding dues with aging buckets.
  Future<List<AgingBucket>> getOutstandingDuesAging() async {
    final now = DateTime.now();
    final query = '''
      SELECT 
        i.id,
        i.total,
        i.due_date,
        i.status
      FROM invoices i
      WHERE i.status IN ('unpaid', 'partial')
        AND i.status != 'voided'
        AND i.status != 'waived'
    ''';

    final results = await _db.customSelect(query).get();

    double bucket0_30 = 0, bucket31_60 = 0, bucket60plus = 0;
    int count0_30 = 0, count31_60 = 0, count60plus = 0;

    for (final row in results) {
      final dueDate = row.read<DateTime>('due_date');
      final amount = row.read<double>('total');
      final daysOverdue = now.difference(dueDate).inDays;

      if (daysOverdue <= 30) {
        bucket0_30 += amount;
        count0_30++;
      } else if (daysOverdue <= 60) {
        bucket31_60 += amount;
        count31_60++;
      } else {
        bucket60plus += amount;
        count60plus++;
      }
    }

    return [
      AgingBucket(label: '0-30 days', amount: bucket0_30, count: count0_30, color: const Color(0xFF16A34A)),
      AgingBucket(label: '31-60 days', amount: bucket31_60, count: count31_60, color: const Color(0xFFF59E0B)),
      AgingBucket(label: '60+ days', amount: bucket60plus, count: count60plus, color: const Color(0xFFDC2626)),
    ];
  }

  /// Batch-wise income report.
  Future<List<BatchIncomeSummary>> getBatchIncomeReport(ReportDateRange range) async {
    final query = '''
      SELECT 
        b.id as batch_id,
        b.name as batch_name,
        COALESCE(SUM(p.amount), 0) as collected,
        COALESCE(SUM(i.total), 0) as expected,
        COUNT(DISTINCT sb.student_id) as student_count
      FROM batches b
      LEFT JOIN student_batches sb ON sb.batch_id = b.id
      LEFT JOIN invoices i ON i.student_id = sb.student_id
      LEFT JOIN payments p ON p.invoice_id = i.id AND p.status = 'normal'
      WHERE b.is_active = 1
        AND (i.period_month IS NULL OR (
          i.period_month >= ? AND i.period_month <= ?
        ))
      GROUP BY b.id, b.name
      ORDER BY collected DESC
    ''';

    final startPeriod = '${range.start.year}-${range.start.month.toString().padLeft(2, '0')}';
    final endPeriod = '${range.end.year}-${range.end.month.toString().padLeft(2, '0')}';

    final results = await _db.customSelect(query,
      variables: [Variable<String>(startPeriod), Variable<String>(endPeriod)],
    ).get();

    return results.map((row) {
      final collected = row.read<double>('collected');
      final expected = row.read<double>('expected');
      return BatchIncomeSummary(
        batchId: row.read<String>('batch_id'),
        batchName: row.read<String>('batch_name'),
        collected: collected,
        expected: expected,
        studentCount: row.read<int>('student_count') ?? 0,
        collectionRate: expected > 0 ? collected / expected : 0.0,
      );
    }).toList();
  }

  /// Payment method breakdown.
  Future<List<PaymentMethodBreakdown>> getPaymentMethodBreakdown(ReportDateRange range) async {
    final query = '''
      SELECT 
        p.method,
        COALESCE(SUM(p.amount), 0) as amount,
        COUNT(*) as count
      FROM payments p
      WHERE p.status = 'normal'
        AND p.paid_on >= ?
        AND p.paid_on <= ?
      GROUP BY p.method
      ORDER BY amount DESC
    ''';

    final results = await _db.customSelect(query,
      variables: [
        Variable<DateTime>(range.start),
        Variable<DateTime>(range.end),
      ],
    ).get();

    final totalAmount = results.fold<double>(0, (sum, r) => sum + r.read<double>('amount'));

    return results.map((row) {
      final amount = row.read<double>('amount');
      return PaymentMethodBreakdown(
        method: row.read<String>('method'),
        amount: amount,
        count: row.read<int>('count') ?? 0,
        percentage: totalAmount > 0 ? amount / totalAmount : 0,
      );
    }).toList();
  }

  /// Student statements (all invoices + payments for a student).
  Future<StudentStatement> getStudentStatement(
      String studentId, ReportDateRange range) async {
    final student = await (_db.select(_db.students)
          ..where((s) => s.id.equals(studentId)))
        .getSingleOrNull();

    if (student == null) {
      throw Exception('Student not found');
    }

    final startPeriod = '${range.start.year}-${range.start.month.toString().padLeft(2, '0')}';
    final endPeriod = '${range.end.year}-${range.end.month.toString().padLeft(2, '0')}';

    // Invoices
    final invoices = await (_db.select(_db.invoices)
          ..where((i) =>
              i.studentId.equals(studentId) &
              i.periodMonth.compareTo(startPeriod) >= 0 &
              i.periodMonth.compareTo(endPeriod) <= 0 &
              i.status.notEquals('voided'))
          ..orderBy([(i) => OrderingTerm((i) => periodMonth, OrderingTerm.asc)]))
        .get();

    // Payments
    final payments = await (_db.select(_db.payments)
          ..where((p) =>
              p.studentId.equals(studentId) &
              p.paidOn.isBiggerOrEqualValue(range.start) &
              p.paidOn.isSmallerOrEqualValue(range.end) &
              p.status.equals('normal'))
          ..orderBy([(p) => OrderingTerm((p) => paidOn, OrderingTerm.asc)]))
        .get();

    return StudentStatement(
      studentId: student.id,
      studentName: student.name,
      guardianName: student.guardianName ?? '',
      invoices: invoices,
      payments: payments,
    );
  }

  /// Annual summary.
  Future<AnnualSummary> getAnnualSummary(int year) async {
    final start = DateTime(year, 1, 1);
    final end = DateTime(year, 12, 31);

    final incomeResult = await _db.customSelect(
      'SELECT COALESCE(SUM(p.amount), 0) as total '
      'FROM payments p '
      'WHERE p.status = ? AND p.paid_on >= ? AND p.paid_on <= ?',
      variables: [Variable<String>('normal'), Variable<DateTime>(start), Variable<DateTime>(end)],
    ).getSingle();
    final totalIncome = incomeResult.read<double>('total') ?? 0.0;

    final expenseResult = await _db.customSelect(
      'SELECT COALESCE(SUM(amount), 0) as total '
      'FROM expenses '
      'WHERE date >= ? AND date <= ?',
      variables: [Variable<DateTime>(start), Variable<DateTime>(end)],
    ).getSingle();
    final totalExpenses = expenseResult.read<double>('total') ?? 0.0;

    // Monthly breakdown
    final monthly = await getMonthlyCollectionReport(
      ReportDateRange(start: start, end: end),
    );

    return AnnualSummary(
      year: year,
      totalIncome: totalIncome,
      totalExpenses: totalExpenses,
      netProfit: totalIncome - totalExpenses,
      profitMargin: totalIncome > 0 ? (totalIncome - totalExpenses) / totalIncome : 0,
      monthlyBreakdown: monthly,
    );
  }

  /// Expenses breakdown by category.
  Future<List<ExpenseSummary>> getExpenseBreakdown(ReportDateRange range) async {
    final query = '''
      SELECT 
        category,
        COALESCE(SUM(amount), 0) as amount,
        COUNT(*) as count
      FROM expenses
      WHERE date >= ? AND date <= ?
      GROUP BY category
      ORDER BY amount DESC
    ''';

    final results = await _db.customSelect(query,
      variables: [
        Variable<DateTime>(range.start),
        Variable<DateTime>(range.end),
      ],
    ).get();

    return results.map((row) => ExpenseSummary(
      category: row.read<String?>('category') ?? 'Uncategorized',
      amount: row.read<double>('amount'),
      count: row.read<int>('count') ?? 0,
    )).toList();
  }

  /// Profit view summary.
  Future<ProfitSummary> getProfitSummary(ReportDateRange range) async {
    final incomeResult = await _db.customSelect(
      'SELECT COALESCE(SUM(p.amount), 0) as total '
      'FROM payments p '
      'WHERE p.status = ? AND p.paid_on >= ? AND p.paid_on <= ?',
      variables: [Variable<String>('normal'), Variable<DateTime>(range.start), Variable<DateTime>(range.end)],
    ).getSingle();
    final totalIncome = incomeResult.read<double>('total') ?? 0.0;

    final expenseResult = await _db.customSelect(
      'SELECT COALESCE(SUM(amount), 0) as total '
      'FROM expenses '
      'WHERE date >= ? AND date <= ?',
      variables: [Variable<DateTime>(range.start), Variable<DateTime>(range.end)],
    ).getSingle();
    final totalExpenses = expenseResult.read<double>('total') ?? 0.0;

    return ProfitSummary(
      totalIncome: totalIncome,
      totalExpenses: totalExpenses,
      netProfit: totalIncome - totalExpenses,
      profitMargin: totalIncome > 0 ? (totalIncome - totalExpenses) / totalIncome : 0,
    );
  }
}

/// Student statement combining invoices and payments.
class StudentStatement {
  final String studentId;
  final String studentName;
  final String guardianName;
  final List<dynamic> invoices;
  final List<dynamic> payments;

  const StudentStatement({
    required this.studentId,
    required this.studentName,
    required this.guardianName,
    required this.invoices,
    required this.payments,
  });
}

/// Annual summary with monthly breakdown.
class AnnualSummary {
  final int year;
  final double totalIncome;
  final double totalExpenses;
  final double netProfit;
  final double profitMargin;
  final List<MonthlyIncome> monthlyBreakdown;

  const AnnualSummary({
    required this.year,
    required this.totalIncome,
    required this.totalExpenses,
    required this.netProfit,
    required this.profitMargin,
    required this.monthlyBreakdown,
  });
}
