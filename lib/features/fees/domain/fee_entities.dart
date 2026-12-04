import 'package:equatable/equatable.dart';

/// Discount types supported on a fee plan or invoice.
enum DiscountType { none, percent, flat }

/// Fee billing frequency.
enum BillingFrequency { monthly, quarterly, oneTime }

/// Payment methods supported.
enum PaymentMethod { cash, bKash, nagad, bank, other }

/// Invoice status.
enum InvoiceStatus { unpaid, partial, paid, waived, voided }

/// Payment status (for audit trail).
enum PaymentStatus { normal, reversed }

/// A fee plan attached to a student — defines how much and how often to bill.
class FeePlan extends Equatable {
  final String id;
  final String studentId;
  final BillingFrequency frequency;
  final double amount;
  final int billingDay; // 1-28 for monthly; for quarterly, the day of the first month
  final DateTime startDate;
  final DateTime? endDate;
  final DiscountType discountType;
  final double discountValue;
  final bool isSiblingDiscount;
  final bool isScholarship; // full waiver if true
  final DateTime createdAt;
  final DateTime updatedAt;

  const FeePlan({
    required this.id,
    required this.studentId,
    this.frequency = BillingFrequency.monthly,
    required this.amount,
    required this.billingDay,
    required this.startDate,
    this.endDate,
    this.discountType = DiscountType.none,
    this.discountValue = 0,
    this.isSiblingDiscount = false,
    this.isScholarship = false,
    required this.createdAt,
    required this.updatedAt,
  });

  @override
  List<Object?> get props => [
        id, studentId, frequency, amount, billingDay, startDate, endDate,
        discountType, discountValue, isSiblingDiscount, isScholarship,
        createdAt, updatedAt,
      ];

  /// Effective discount amount for a given invoice amount.
  double effectiveDiscount(double invoiceAmount) {
    if (isScholarship) return invoiceAmount; // full waiver
    switch (discountType) {
      case DiscountType.percent:
        return invoiceAmount * (discountValue / 100);
      case DiscountType.flat:
        return discountValue.clamp(0, invoiceAmount);
      case DiscountType.none:
        return 0;
    }
  }

  FeePlan copyWith({
    String? id,
    String? studentId,
    BillingFrequency? frequency,
    double? amount,
    int? billingDay,
    DateTime? startDate,
    DateTime? endDate,
    DiscountType? discountType,
    double? discountValue,
    bool? isSiblingDiscount,
    bool? isScholarship,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return FeePlan(
      id: id ?? this.id,
      studentId: studentId ?? this.studentId,
      frequency: frequency ?? this.frequency,
      amount: amount ?? this.amount,
      billingDay: billingDay ?? this.billingDay,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      discountType: discountType ?? this.discountType,
      discountValue: discountValue ?? this.discountValue,
      isSiblingDiscount: isSiblingDiscount ?? this.isSiblingDiscount,
      isScholarship: isScholarship ?? this.isScholarship,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// A generated invoice for a student for a specific period.
class Invoice extends Equatable {
  final String id;
  final String studentId;
  final String periodMonth; // YYYY-MM
  final String title;
  final double amount; // base amount before discount/late fee
  final double discount;
  final double lateFee;
  final double total; // amount - discount + lateFee
  final InvoiceStatus status;
  final DateTime dueDate;
  final DateTime? paidDate; // when fully paid
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? voidReason;
  final DateTime? voidedAt;
  final String? voidedBy;

  const Invoice({
    required this.id,
    required this.studentId,
    required this.periodMonth,
    required this.title,
    required this.amount,
    this.discount = 0,
    this.lateFee = 0,
    required this.total,
    this.status = InvoiceStatus.unpaid,
    required this.dueDate,
    this.paidDate,
    required this.createdAt,
    required this.updatedAt,
    this.voidReason,
    this.voidedAt,
    this.voidedBy,
  });

  @override
  List<Object?> get props => [
        id, studentId, periodMonth, title, amount, discount, lateFee, total,
        status, dueDate, paidDate, createdAt, updatedAt, voidReason,
        voidedAt, voidedBy,
      ];

  /// Balance = total - sum of payments (not reversed).
  double balance(double totalPaid) => total - totalPaid;

  bool get isVoided => status == InvoiceStatus.voided;
  bool get isWaived => status == InvoiceStatus.waived;

  Invoice copyWith({
    String? id,
    String? studentId,
    String? periodMonth,
    String? title,
    double? amount,
    double? discount,
    double? lateFee,
    double? total,
    InvoiceStatus? status,
    DateTime? dueDate,
    DateTime? paidDate,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? voidReason,
    DateTime? voidedAt,
    String? voidedBy,
  }) {
    return Invoice(
      id: id ?? this.id,
      studentId: studentId ?? this.studentId,
      periodMonth: periodMonth ?? this.periodMonth,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      discount: discount ?? this.discount,
      lateFee: lateFee ?? this.lateFee,
      total: total ?? this.total,
      status: status ?? this.status,
      dueDate: dueDate ?? this.dueDate,
      paidDate: paidDate ?? this.paidDate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      voidReason: voidReason ?? this.voidReason,
      voidedAt: voidedAt ?? this.voidedAt,
      voidedBy: voidedBy ?? this.voidedBy,
    );
  }
}

/// A payment made against an invoice (or advance).
class Payment extends Equatable {
  final String id;
  final String? invoiceId; // null for advance payments
  final String studentId;
  final double amount;
  final PaymentMethod method;
  final String? referenceNo;
  final DateTime paidOn;
  final String? note;
  final String? receiptNo;
  final PaymentStatus status;
  final String? reversedReason;
  final DateTime? reversedAt;
  final String? reversedBy;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Payment({
    required this.id,
    this.invoiceId,
    required this.studentId,
    required this.amount,
    this.method = PaymentMethod.cash,
    this.referenceNo,
    required this.paidOn,
    this.note,
    this.receiptNo,
    this.status = PaymentStatus.normal,
    this.reversedReason,
    this.reversedAt,
    this.reversedBy,
    required this.createdAt,
    required this.updatedAt,
  });

  @override
  List<Object?> get props => [
        id, invoiceId, studentId, amount, method, referenceNo, paidOn, note,
        receiptNo, status, reversedReason, reversedAt, reversedBy,
        createdAt, updatedAt,
      ];

  bool get isReversed => status == PaymentStatus.reversed;

  Payment copyWith({
    String? id,
    String? invoiceId,
    String? studentId,
    double? amount,
    PaymentMethod? method,
    String? referenceNo,
    DateTime? paidOn,
    String? note,
    String? receiptNo,
    PaymentStatus? status,
    String? reversedReason,
    DateTime? reversedAt,
    String? reversedBy,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Payment(
      id: id ?? this.id,
      invoiceId: invoiceId ?? this.invoiceId,
      studentId: studentId ?? this.studentId,
      amount: amount ?? this.amount,
      method: method ?? this.method,
      referenceNo: referenceNo ?? this.referenceNo,
      paidOn: paidOn ?? this.paidOn,
      note: note ?? this.note,
      receiptNo: receiptNo ?? this.receiptNo,
      status: status ?? this.status,
      reversedReason: reversedReason ?? this.reversedReason,
      reversedAt: reversedAt ?? this.reversedAt,
      reversedBy: reversedBy ?? this.reversedBy,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// Configuration for late fees.
class LateFeeConfig extends Equatable {
  final bool enabled;
  final int graceDays; // days after due date before late fee applies
  final lateFeeType; // 'flat' | 'perDay'
  final double flatAmount;
  final double perDayAmount;

  const LateFeeConfig({
    this.enabled = true,
    this.graceDays = 0,
    this.lateFeeType = 'flat',
    this.flatAmount = 0,
    this.perDayAmount = 0,
  });

  @override
  List<Object?> get props => [
        enabled, graceDays, lateFeeType, flatAmount, perDayAmount,
      ];

  /// Calculate late fee based on days overdue (after grace period).
  double calculate(int daysOverdue) {
    if (!enabled || daysOverdue <= graceDays) return 0;
    final billableDays = daysOverdue - graceDays;
    switch (lateFeeType) {
      case 'flat':
        return flatAmount;
      case 'perDay':
        return perDayAmount * billableDays;
      default:
        return 0;
    }
  }
}

/// Advance payment / credit on a student account.
class AdvancePayment extends Equatable {
  final String id;
  final String studentId;
  final double amount; // remaining credit
  final DateTime createdAt;
  final DateTime updatedAt;

  const AdvancePayment({
    required this.id,
    required this.studentId,
    required this.amount,
    required this.createdAt,
    required this.updatedAt,
  });

  @override
  List<Object?> get props => [id, studentId, amount, createdAt, updatedAt];
}
