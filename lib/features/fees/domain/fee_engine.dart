import 'package:intl/intl.dart';

import '../domain/fee_entities.dart';

/// Pure fee calculation engine — no DB, no UI dependencies.
class FeeEngine {
  FeeEngine({this.lateFeeConfig = const LateFeeConfig()});

  final LateFeeConfig lateFeeConfig;

  /// Generate an invoice from a fee plan for a given period month.
  Invoice generateInvoice({
    required String studentId,
    required String periodMonth, // YYYY-MM
    required double baseAmount,
    required DateTime dueDate,
    String? title,
  }) {
    final discount = _calculateDiscount(baseAmount);
    final lateFee = 0.0; // late fees calculated later, not at generation
    final total = baseAmount - discount + lateFee;

    return Invoice(
      id: '', // assigned by repository
      studentId: studentId,
      periodMonth: periodMonth,
      title: title ?? 'Monthly Fee - $periodMonth',
      amount: baseAmount,
      discount: discount,
      lateFee: lateFee,
      total: total,
      status: InvoiceStatus.unpaid,
      dueDate: dueDate,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  /// Calculate discount based on fee plan settings.
  double _calculateDiscount(double amount) {
    // Subclasses or callers can override; this is a base implementation.
    return 0;
  }

  /// Calculate late fee for an invoice based on current date.
  double calculateLateFee({
    required Invoice invoice,
    required DateTime now,
  }) {
    if (invoice.status != InvoiceStatus.unpaid) return 0;
    if (invoice.lateFee > 0) return invoice.lateFee; // already set

    final daysOverdue = now.difference(invoice.dueDate).inDays;
    return lateFeeConfig.calculate(daysOverdue);
  }

  /// Recalculate invoice total with late fee applied.
  Invoice applyLateFee(Invoice invoice, DateTime now) {
    if (invoice.status != InvoiceStatus.unpaid) return invoice;
    final newLateFee = calculateLateFee(invoice: invoice, now: now);
    if (newLateFee == invoice.lateFee) return invoice;

    return invoice.copyWith(
      lateFee: newLateFee,
      total: invoice.amount - invoice.discount + newLateFee,
      updatedAt: now,
    );
  }

  /// Apply a payment to an invoice. Returns the updated invoice and any
  /// remaining advance credit.
  ///
  /// [totalPaid] is the sum of all non-reversed payments for this invoice.
  /// [paymentAmount] is the new payment being applied.
  InvoiceResult applyPayment({
    required Invoice invoice,
    required double totalPaid,
    required double paymentAmount,
  }) {
    final newTotalPaid = totalPaid + paymentAmount;
    final balance = invoice.balance(newTotalPaid);

    InvoiceStatus newStatus;
    if (balance <= 0) {
      newStatus = InvoiceStatus.paid;
    } else if (newTotalPaid > 0) {
      newStatus = InvoiceStatus.partial;
    } else {
      newStatus = InvoiceStatus.unpaid;
    }

    final overpayment = balance < 0 ? -balance : 0.0;

    return InvoiceResult(
      invoice: invoice.copyWith(
        status: newStatus,
        paidDate: newStatus == InvoiceStatus.paid ? DateTime.now() : null,
        updatedAt: DateTime.now(),
      ),
      overpayment: overpayment,
    );
  }

  /// Void an invoice with a reason. Cannot void a paid invoice.
  Invoice voidInvoice({
    required Invoice invoice,
    required String reason,
    required String voidedBy,
  }) {
    if (invoice.status == InvoiceStatus.paid) {
      throw StateError('Cannot void a paid invoice');
    }
    if (invoice.isVoided) {
      throw StateError('Invoice is already voided');
    }
    return invoice.copyWith(
      status: InvoiceStatus.voided,
      voidReason: reason,
      voidedAt: DateTime.now(),
      voidedBy: voidedBy,
      updatedAt: DateTime.now(),
    );
  }

  /// Waive an invoice (mark as waived, no balance due).
  Invoice waiveInvoice({
    required Invoice invoice,
    required String reason,
    required String voidedBy,
  }) {
    return invoice.copyWith(
      status: InvoiceStatus.waived,
      voidReason: reason,
      voidedAt: DateTime.now(),
      voidedBy: voidedBy,
      updatedAt: DateTime.now(),
    );
  }

  /// Reverse a payment (audit trail — mark as reversed, don't delete).
  Payment reversePayment({
    required Payment payment,
    required String reason,
    required String reversedBy,
  }) {
    if (payment.isReversed) {
      throw StateError('Payment is already reversed');
    }
    return payment.copyWith(
      status: PaymentStatus.reversed,
      reversedReason: reason,
      reversedAt: DateTime.now(),
      reversedBy: reversedBy,
      updatedAt: DateTime.now(),
    );
  }

  /// Determine invoice status from balance.
  InvoiceStatus statusForBalance(double balance, double totalPaid) {
    if (totalPaid <= 0) return InvoiceStatus.unpaid;
    if (balance <= 0) return InvoiceStatus.paid;
    return InvoiceStatus.partial;
  }

  /// Format period month (YYYY-MM) for display.
  static String formatPeriod(String periodMonth) {
    final parts = periodMonth.split('-');
    if (parts.length != 2) return periodMonth;
    final year = int.tryParse(parts[0]) ?? 0;
    final month = int.tryParse(parts[1]) ?? 0;
    return DateFormat('MMM yyyy').format(DateTime(year, month));
  }

  /// Generate a list of period months between start and end (inclusive).
  static List<String> generatePeriods({
    required DateTime start,
    required DateTime end,
  }) {
    final periods = <String>[];
    var current = DateTime(start.year, start.month);
    final endMonth = DateTime(end.year, end.month);
    while (!current.isAfter(endMonth)) {
      periods.add('${current.year}-${current.month.toString().padLeft(2, '0')}');
      current = DateTime(current.year, current.month + 1);
    }
    return periods;
  }
}

/// Result of applying a payment to an invoice.
class InvoiceResult {
  final Invoice invoice;
  final double overpayment; // credit remaining if overpaid

  const InvoiceResult({required this.invoice, required this.overpayment});
}
