import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../domain/fee_entities.dart';
import '../domain/fee_engine.dart';

/// Repository for invoice, payment, and advance payment operations.
class FeeRepository {
  FeeRepository(this._db, this._engine);

  final AppDatabase _db;
  final FeeEngine _engine;
  static const _uuid = Uuid();

  // ── Invoices ─────────────────────────────────────────────────────

  /// Watch invoices for a given month.
  Stream<List<Invoice>> watchInvoicesForMonth(String periodMonth) {
    return (_db.select(_db.invoices)
          ..where((i) =>
              i.periodMonth.equals(periodMonth) & i.status.notEquals('voided')))
        .map((rows) => rows.map(_invoiceFromRow).toList());
  }

  /// Watch all invoices for a student (ledger).
  Stream<List<Invoice>> watchStudentInvoices(String studentId) {
    return (_db.select(_db.invoices)
          ..where((i) => i.studentId.equals(studentId)))
        .map((rows) => rows.map(_invoiceFromRow).toList());
  }

  /// Get a single invoice by id.
  Future<Invoice?> getInvoice(String id) async {
    final row = await (_db.select(_db.invoices)
          ..where((i) => i.id.equals(id)))
        .getSingleOrNull();
    return row != null ? _invoiceFromRow(row) : null;
  }

  /// Get invoices for a student with a specific status.
  Future<List<Invoice>> getInvoicesByStudentAndStatus(
      String studentId, InvoiceStatus status) async {
    final rows = await (_db.select(_db.invoices)
          ..where((i) =>
              i.studentId.equals(studentId) & i.status.equals(status.name)))
        .get();
    return rows.map(_invoiceFromRow).toList();
  }

  /// Create an invoice.
  Future<String> createInvoice(Invoice invoice) async {
    final id = _uuid.v4();
    await _db.into(_db.invoices).insert(
          InvoicesCompanion.insert(
            id: Value(id),
            studentId: Value(invoice.studentId),
            periodMonth: Value(invoice.periodMonth),
            title: Value(invoice.title),
            amount: Value(invoice.amount),
            discount: Value(invoice.discount),
            lateFee: Value(invoice.lateFee),
            total: Value(invoice.total),
            status: Value(invoice.status.name),
            dueDate: Value(invoice.dueDate),
            paidDate: Value(invoice.paidDate),
            createdAt: Value(invoice.createdAt),
            updatedAt: Value(invoice.updatedAt),
            voidReason: Value(invoice.voidReason),
            voidedAt: Value(invoice.voidedAt),
            voidedBy: Value(invoice.voidedBy),
          ),
        );
    return id;
  }

  /// Update an invoice.
  Future<void> updateInvoice(Invoice invoice) async {
    await _db.update(_db.invoices).replace(
          InvoicesCompanion(
            id: Value(invoice.id),
            studentId: Value(invoice.studentId),
            periodMonth: Value(invoice.periodMonth),
            title: Value(invoice.title),
            amount: Value(invoice.amount),
            discount: Value(invoice.discount),
            lateFee: Value(invoice.lateFee),
            total: Value(invoice.total),
            status: Value(invoice.status.name),
            dueDate: Value(invoice.dueDate),
            paidDate: Value(invoice.paidDate),
            createdAt: Value(invoice.createdAt),
            updatedAt: Value(invoice.updatedAt),
            voidReason: Value(invoice.voidReason),
            voidedAt: Value(invoice.voidedAt),
            voidedBy: Value(invoice.voidedBy),
          ),
        );
  }

  // ── Payments ─────────────────────────────────────────────────────

  /// Watch payments for a student (ledger).
  Stream<List<Payment>> watchStudentPayments(String studentId) {
    return (_db.select(_db.payments)
          ..where((p) => p.studentId.equals(studentId)))
        .map((rows) => rows.map(_paymentFromRow).toList());
  }

  /// Get all payments for an invoice (non-reversed).
  Future<double> getTotalPaidForInvoice(String invoiceId) async {
    final payments = await (_db.select(_db.payments)
          ..where((p) =>
              p.invoiceId.equals(invoiceId) &
              p.status.equals('normal')))
        .get();
    return payments.fold(0.0, (sum, p) => sum + p.amount);
  }

  /// Get all payments for a student (non-reversed).
  Future<List<Payment>> getStudentPayments(String studentId) async {
    final rows = await (_db.select(_db.payments)
          ..where((p) =>
              p.studentId.equals(studentId) & p.status.equals('normal')))
        .get();
    return rows.map(_paymentFromRow).toList();
  }

  /// Record a payment against an invoice.
  Future<String> recordPayment({
    required String studentId,
    required String? invoiceId,
    required double amount,
    required PaymentMethod method,
    String? referenceNo,
    required DateTime paidOn,
    String? note,
  }) async {
    final id = _uuid.v4();
    final receiptNo = await _generateReceiptNo();

    await _db.into(_db.payments).insert(
          PaymentsCompanion.insert(
            id: Value(id),
            invoiceId: Value(invoiceId),
            studentId: Value(studentId),
            amount: Value(amount),
            method: Value(method.name),
            referenceNo: Value(referenceNo),
            paidOn: Value(paidOn),
            note: Value(note),
            receiptNo: Value(receiptNo),
            status: const Value('normal'),
            createdAt: Value(DateTime.now()),
            updatedAt: Value(DateTime.now()),
          ),
        );
    return id;
  }

  /// Update invoice status after a payment.
  Future<void> recalculateInvoiceStatus(String invoiceId) async {
    final invoice = await getInvoice(invoiceId);
    if (invoice == null || invoice.isVoided || invoice.isWaived) return;

    final totalPaid = await getTotalPaidForInvoice(invoiceId);
    final balance = invoice.balance(totalPaid);

    InvoiceStatus newStatus;
    if (balance <= 0) {
      newStatus = InvoiceStatus.paid;
    } else if (totalPaid > 0) {
      newStatus = InvoiceStatus.partial;
    } else {
      newStatus = InvoiceStatus.unpaid;
    }

    await _db.update(_db.invoices).replace(
          InvoicesCompanion(
            id: Value(invoice.id),
            studentId: Value(invoice.studentId),
            periodMonth: Value(invoice.periodMonth),
            title: Value(invoice.title),
            amount: Value(invoice.amount),
            discount: Value(invoice.discount),
            lateFee: Value(invoice.lateFee),
            total: Value(invoice.total),
            status: Value(newStatus.name),
            dueDate: Value(invoice.dueDate),
            paidDate: newStatus == InvoiceStatus.paid
                ? Value(DateTime.now())
                : Value(invoice.paidDate),
            createdAt: Value(invoice.createdAt),
            updatedAt: Value(DateTime.now()),
            voidReason: Value(invoice.voidReason),
            voidedAt: Value(invoice.voidedAt),
            voidedBy: Value(invoice.voidedBy),
          ),
        );
  }

  /// Reverse a payment (mark as reversed, keep audit trail).
  Future<void> reversePayment({
    required String paymentId,
    required String reason,
    required String reversedBy,
  }) async {
    await (_db.update(_db.payments)
          ..where((p) => p.id.equals(paymentId)))
        .write(
      PaymentsCompanion(
        status: Value(PaymentStatus.reversed.name),
        reversedReason: Value(reason),
        reversedAt: Value(DateTime.now()),
        reversedBy: Value(reversedBy),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  // ── Advance Payments ────────────────────────────────────────────

  /// Watch advance payments (credits) for a student.
  Stream<List<AdvancePayment>> watchAdvancePayments(String studentId) {
    return (_db.select(_db.advancePayments)
          ..where((a) => a.studentId.equals(studentId)))
        .map((rows) => rows.map(_advanceFromRow).toList());
  }

  /// Get total advance credit for a student.
  Future<double> getAdvanceCredit(String studentId) async {
    final rows = await (_db.select(_db.advancePayments)
          ..where((a) => a.studentId.equals(studentId)))
        .get();
    return rows.fold(0.0, (sum, a) => sum + a.amount);
  }

  /// Add an advance payment (overpayment credit).
  Future<void> addAdvance(String studentId, double amount) async {
    if (amount <= 0) return;
    await _db.into(_db.advancePayments).insert(
          AdvancePaymentsCompanion.insert(
            id: Value(_uuid.v4()),
            studentId: Value(studentId),
            amount: Value(amount),
            createdAt: Value(DateTime.now()),
            updatedAt: Value(DateTime.now()),
          ),
        );
  }

  /// Auto-apply advance credit to an invoice. Returns the amount applied.
  Future<double> autoApplyAdvance(String studentId, String invoiceId) async {
    final credit = await getAdvanceCredit(studentId);
    if (credit <= 0) return 0;

    final invoice = await getInvoice(invoiceId);
    if (invoice == null) return 0;

    final totalPaid = await getTotalPaidForInvoice(invoiceId);
    final balance = invoice.balance(totalPaid);
    if (balance <= 0) return 0;

    final applyAmount = credit.clamp(0, balance);
    await recordPayment(
      studentId: studentId,
      invoiceId: invoiceId,
      amount: applyAmount,
      method: PaymentMethod.other,
      paidOn: DateTime.now(),
      note: 'Advance payment auto-applied',
    );
    await recalculateInvoiceStatus(invoiceId);

    // Reduce advance credit
    await (_db.update(_db.advancePayments)
          ..where((a) => a.studentId.equals(studentId)))
        .write(
      AdvancePaymentsCompanion(
        amount: Value(credit - applyAmount),
        updatedAt: Value(DateTime.now()),
      ),
    );

    return applyAmount;
  }

  // ── Late Fee Config ─────────────────────────────────────────────

  /// Watch late fee config (single row).
  Stream<LateFeeConfig?> watchLateFeeConfig() {
    return (_db.select(_db.lateFeeConfigs)
          ..limit(1))
        .map((rows) => rows.isEmpty ? null : _lateFeeFromRow(rows.first));
  }

  /// Get current late fee config.
  Future<LateFeeConfig> getLateFeeConfig() async {
    final rows = await _db.select(_db.lateFeeConfigs).get();
    if (rows.isEmpty) {
      // Return default
      return const LateFeeConfig();
    }
    return _lateFeeFromRow(rows.first);
  }

  /// Update late fee config.
  Future<void> updateLateFeeConfig(LateFeeConfig config) async {
    final rows = await _db.select(_db.lateFeeConfigs).get();
    if (rows.isEmpty) {
      await _db.into(_db.lateFeeConfigs).insert(
            LateFeeConfigsCompanion.insert(
              id: Value(_uuid.v4()),
              enabled: Value(config.enabled),
              graceDays: Value(config.graceDays),
              lateFeeType: Value(config.lateFeeType),
              flatAmount: Value(config.flatAmount),
              perDayAmount: Value(config.perDayAmount),
              createdAt: Value(DateTime.now()),
              updatedAt: Value(DateTime.now()),
            ),
          );
    } else {
      await _db.update(_db.lateFeeConfigs).replace(
            LateFeeConfigsCompanion(
              id: Value(rows.first.id),
              enabled: Value(config.enabled),
              graceDays: Value(config.graceDays),
              lateFeeType: Value(config.lateFeeType),
              flatAmount: Value(config.flatAmount),
              perDayAmount: Value(config.perDayAmount),
              createdAt: Value(rows.first.createdAt),
              updatedAt: Value(DateTime.now()),
            ),
          );
    }
  }

  // ── Helpers ─────────────────────────────────────────────────────

  /// Generate receipt number: TM-YYYY-NNNN.
  Future<String> _generateReceiptNo() async {
    final year = DateTime.now().year;
    final prefix = 'TM-$year-';
    final existing = await (_db.select(_db.payments)
          ..where((p) => p.receiptNo.like('$prefix%')))
        .get();
    final seq = existing.length + 1;
    return '$prefix${seq.toString().padLeft(4, '0')}';
  }

  Invoice _invoiceFromRow(Invoice row) => Invoice(
        id: row.id,
        studentId: row.studentId,
        periodMonth: row.periodMonth,
        title: row.title,
        amount: row.amount,
        discount: row.discount,
        lateFee: row.lateFee,
        total: row.total,
        status: InvoiceStatus.values.byName(row.status),
        dueDate: row.dueDate,
        paidDate: row.paidDate,
        createdAt: row.createdAt,
        updatedAt: row.updatedAt,
        voidReason: row.voidReason,
        voidedAt: row.voidedAt,
        voidedBy: row.voidedBy,
      );

  Payment _paymentFromRow(Payment row) => Payment(
        id: row.id,
        invoiceId: row.invoiceId,
        studentId: row.studentId,
        amount: row.amount,
        method: PaymentMethod.values.byName(row.method),
        referenceNo: row.referenceNo,
        paidOn: row.paidOn,
        note: row.note,
        receiptNo: row.receiptNo,
        status: PaymentStatus.values.byName(row.status),
        reversedReason: row.reversedReason,
        reversedAt: row.reversedAt,
        reversedBy: row.reversedBy,
        createdAt: row.createdAt,
        updatedAt: row.updatedAt,
      );

  AdvancePayment _advanceFromRow(AdvancePayment row) => AdvancePayment(
        id: row.id,
        studentId: row.studentId,
        amount: row.amount,
        createdAt: row.createdAt,
        updatedAt: row.updatedAt,
      );

  LateFeeConfig _lateFeeFromRow(LateFeeConfig row) => LateFeeConfig(
        enabled: row.enabled,
        graceDays: row.graceDays,
        lateFeeType: row.lateFeeType,
        flatAmount: row.flatAmount,
        perDayAmount: row.perDayAmount,
      );
}
