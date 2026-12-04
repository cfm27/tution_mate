import 'dart:async';

import 'package:drift/drift.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../core/database/app_database.dart';
import '../domain/fee_entities.dart';
import '../domain/fee_engine.dart';

/// Service for auto-generating monthly invoices.
///
/// Runs on: (1) each app open (catch-up for missed months), (2) daily
/// background check for bills due today.
class InvoiceGenerationService {
  InvoiceGenerationService(this._db, this._engine);

  final AppDatabase _db;
  final FeeEngine _engine;
  static const _uuid = Uuid();

  /// Catch-up: generate any missing invoices for all active students from
  /// their plan start date through the current month. Call on app open.
  Future<void> catchUp() async {
    final plans = await _db.select(_db.feePlans).get();
    final now = DateTime.now();
    final currentPeriod =
        '${now.year}-${now.month.toString().padLeft(2, '0')}';

    for (final plan in plans) {
      await _generateMissingForPlan(plan, currentPeriod);
    }
  }

  /// Daily check: generate invoices for students whose billing day is today.
  Future<void> checkBillingDay() async {
    final now = DateTime.now();
    final today = now.day;
    final currentPeriod =
        '${now.year}-${now.month.toString().padLeft(2, '0')}';

    final plans = await (_db.select(_db.feePlans)
          ..where((p) => p.billingDay.equals(today)))
        .get();

    for (final plan in plans) {
      await _generateForPeriod(plan, currentPeriod);
    }
  }

  /// Generate invoices for a specific period for all active plans.
  Future<void> generateForPeriod(String periodMonth) async {
    final plans = await _db.select(_db.feePlans).get();
    for (final plan in plans) {
      await _generateForPeriod(plan, periodMonth);
    }
  }

  /// Generate missing invoices for a single plan from start to current period.
  Future<void> _generateMissingForPlan(
      FeePlanData plan, String currentPeriod) async {
    final start = plan.startDate;
    final now = DateTime.now();
    final end = DateTime(now.year, now.month);

    var current = DateTime(start.year, start.month);
    while (!current.isAfter(end)) {
      final period =
          '${current.year}-${current.month.toString().padLeft(2, '0')}';
      if (plan.endDate != null && current.isAfter(plan.endDate!)) break;

      await _generateForPeriodEntity(plan, period);
      current = DateTime(current.year, current.month + 1);
    }
  }

  Future<void> _generateForPeriod(FeePlanData plan, String periodMonth) async {
    await _generateForPeriodEntity(plan, periodMonth);
  }

  Future<void> _generateForPeriodEntity(
      FeePlanData plan, String periodMonth) async {
    // Check if invoice already exists for this student + period (non-voided)
    final existing = await (_db.select(_db.invoices)
          ..where((i) =>
              i.studentId.equals(plan.studentId) &
              i.periodMonth.equals(periodMonth) &
              i.status.notEquals('voided')))
        .getSingleOrNull();

    if (existing != null) return; // already exists

    final parts = periodMonth.split('-');
    final year = int.tryParse(parts[0]) ?? DateTime.now().year;
    final month = int.tryParse(parts[1]) ?? DateTime.now().month;
    final dueDate = DateTime(year, month, plan.billingDay.clamp(1, 28));

    final baseAmount = plan.amount;
    final discount = _applyDiscount(
        baseAmount, plan.discountType, plan.discountValue, plan.isScholarship);
    final total = baseAmount - discount;

    await _db.into(_db.invoices).insert(
          InvoicesCompanion.insert(
            id: Value(_uuid.v4()),
            studentId: Value(plan.studentId),
            periodMonth: Value(periodMonth),
            title: Value(
                '${_planTitle(plan)} - ${FeeEngine.formatPeriod(periodMonth)}'),
            amount: Value(baseAmount),
            discount: Value(discount),
            lateFee: const Value(0),
            total: Value(total),
            status: const Value('unpaid'),
            dueDate: Value(dueDate),
            createdAt: Value(DateTime.now()),
            updatedAt: Value(DateTime.now()),
          ),
        );
  }

  double _applyDiscount(double amount, String type, double value,
      bool isScholarship) {
    if (isScholarship) return amount;
    switch (type) {
      case 'percent':
        return amount * (value / 100);
      case 'flat':
        return value.clamp(0, amount);
      default:
        return 0;
    }
  }

  String _planTitle(FeePlanData plan) {
    switch (plan.frequency) {
      case 'monthly':
        return 'Monthly Fee';
      case 'quarterly':
        return 'Quarterly Fee';
      case 'oneTime':
        return 'One-time Fee';
      default:
        return 'Fee';
    }
  }
}

/// Typed view of a fee plan row from Drift.
class FeePlanData {
  final String id;
  final String studentId;
  final String frequency;
  final double amount;
  final int billingDay;
  final DateTime startDate;
  final DateTime? endDate;
  final String discountType;
  final double discountValue;
  final bool isSiblingDiscount;
  final bool isScholarship;

  FeePlanData({
    required this.id,
    required this.studentId,
    required this.frequency,
    required this.amount,
    required this.billingDay,
    required this.startDate,
    this.endDate,
    required this.discountType,
    required this.discountValue,
    required this.isSiblingDiscount,
    required this.isScholarship,
  });
}
