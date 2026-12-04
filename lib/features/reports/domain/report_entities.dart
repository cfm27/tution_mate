import 'package:equatable/equatable.dart';

/// Aggregated data for the home dashboard hero card.
class DashboardSummary extends Equatable {
  final double expected;
  final double collected;
  final double pending;
  final double collectionRate;
  final int overdueCount;
  final int todayClassesCount;
  final int todayAttendanceTaken;
  final double recentPaymentsSum;

  const DashboardSummary({
    required this.expected,
    required this.collected,
    required this.pending,
    required this.collectionRate,
    required this.overdueCount,
    required this.todayClassesCount,
    required this.todayAttendanceTaken,
    required this.recentPaymentsSum,
  });

  @override
  List<Object?> get props => [
        expected, collected, pending, collectionRate,
        overdueCount, todayClassesCount, todayAttendanceTaken, recentPaymentsSum,
      ];
}

/// A student who needs attention (overdue payment).
class OverdueStudent extends Equatable {
  final String studentId;
  final String studentName;
  final String guardianName;
  final String guardianPhone;
  final String batchName;
  final double amountDue;
  final int overdueDays;
  final DateTime dueDate;
  final DateTime? lastRemindedAt;

  const OverdueStudent({
    required this.studentId,
    required this.studentName,
    required this.guardianName,
    required this.guardianPhone,
    required this.batchName,
    required this.amountDue,
    required this.overdueDays,
    required this.dueDate,
    this.lastRemindedAt,
  });

  @override
  List<Object?> get props => [
        studentId, studentName, guardianName, guardianPhone,
        batchName, amountDue, overdueDays, dueDate, lastRemindedAt,
      ];

  String get urgencyLabel {
    if (overdueDays > 60) return 'Critical';
    if (overdueDays > 30) return 'High';
    if (overdueDays > 14) return 'Medium';
    return 'Low';
  }

  Color get urgencyColor {
    if (overdueDays > 60) return const Color(0xFFDC2626);
    if (overdueDays > 30) return const Color(0xFFF59E0B);
    if (overdueDays > 14) return const Color(0xFF3B82F6);
    return const Color(0xFF16A34A);
  }
}

/// A class scheduled for today.
class TodayClass extends Equatable {
  final String batchId;
  final String batchName;
  final String subject;
  final String classLevel;
  final String startTime;
  final String endTime;
  final int totalStudents;
  final int attendanceTaken;
  final bool isScheduled;

  const TodayClass({
    required this.batchId,
    required this.batchName,
    required this.subject,
    required this.classLevel,
    required this.startTime,
    required this.endTime,
    required this.totalStudents,
    required this.attendanceTaken,
    required this.isScheduled,
  });

  @override
  List<Object?> get props => [
        batchId, batchName, subject, classLevel,
        startTime, endTime, totalStudents, attendanceTaken, isScheduled,
      ];

  String get timeRange => '$startTime - $endTime';
}

/// Recent payment for the feed.
class RecentPayment extends Equatable {
  final String id;
  final String studentName;
  final String batchName;
  final double amount;
  final String method;
  final DateTime paidOn;
  final String receiptNo;

  const RecentPayment({
    required this.id,
    required this.studentName,
    required this.batchName,
    required this.amount,
    required this.method,
    required this.paidOn,
    required this.receiptNo,
  });

  @override
  List<Object?> get props => [
        id, studentName, batchName, amount, method, paidOn, receiptNo,
      ];
}

/// Monthly income data point for chart.
class MonthlyIncome {
  final String period; // YYYY-MM
  final double amount;
  final double expected;
  final int invoiceCount;

  const MonthlyIncome({
    required this.period,
    required this.amount,
    required this.expected,
    required this.invoiceCount,
  });
}

/// Report types available in the Reports center.
enum ReportType {
  monthlyCollection,
  outstandingDues,
  batchWiseIncome,
  paymentMethodBreakdown,
  studentStatements,
  annualSummary,
  expensesProfit,
}

/// Date range for reports.
class ReportDateRange extends Equatable {
  final DateTime start;
  final DateTime end;

  const ReportDateRange({required this.start, required this.end});

  @override
  List<Object?> get props => [start, end];

  String get label {
    return '${_format(start)} - ${_format(end)}';
  }

  static String _format(DateTime d) {
    return '${d.day.toString().padLeft(2, '0')} ${_monthName(d.month)} ${d.year}';
  }

  static String _monthName(int m) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return months[m - 1];
  }
}

/// Aging bucket for outstanding dues.
class AgingBucket {
  final String label;
  final double amount;
  final int count;
  final Color color;

  const AgingBucket({
    required this.label,
    required this.amount,
    required this.count,
    required this.color,
  });
}

/// Batch income summary.
class BatchIncomeSummary {
  final String batchId;
  final String batchName;
  final double collected;
  final double expected;
  final int studentCount;
  final double collectionRate;

  const BatchIncomeSummary({
    required this.batchId,
    required this.batchName,
    required this.collected,
    required this.expected,
    required this.studentCount,
    required this.collectionRate,
  });
}

/// Payment method breakdown.
class PaymentMethodBreakdown {
  final String method;
  final double amount;
  final int count;
  final double percentage;

  const PaymentMethodBreakdown({
    required this.method,
    required this.amount,
    required this.count,
    required this.percentage,
  });
}

/// Expense summary for profit view.
class ExpenseSummary {
  final String category;
  final double amount;
  final int count;

  const ExpenseSummary({
    required this.category,
    required this.amount,
    required this.count,
  });
}

/// Profit view summary.
class ProfitSummary {
  final double totalIncome;
  final double totalExpenses;
  final double netProfit;
  final double profitMargin;

  const ProfitSummary({
    required this.totalIncome,
    required this.totalExpenses,
    required this.netProfit,
    required this.profitMargin,
  });
}
