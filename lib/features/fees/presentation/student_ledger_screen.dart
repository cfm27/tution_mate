import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../students/domain/student_entity.dart';
import '../domain/fee_entities.dart';
import '../domain/fee_engine.dart';
import 'fee_providers.dart';

/// Student ledger: chronological statement of invoices and payments.
class StudentLedgerScreen extends ConsumerWidget {
  const StudentLedgerScreen({super.key, required this.studentId});

  final String studentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invoicesAsync = ref.watch(_studentInvoicesProvider(studentId));
    final paymentsAsync = ref.watch(_studentPaymentsProvider(studentId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Student Ledger'),
      ),
      body: invoicesAsync.when(
        data: (invoices) {
          final payments = paymentsAsync.value ?? [];
          return _LedgerContent(
            studentId: studentId,
            invoices: invoices,
            payments: payments,
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }
}

class _LedgerContent extends StatelessWidget {
  const _LedgerContent({
    required this.studentId,
    required this.invoices,
    required this.payments,
  });

  final String studentId;
  final List<Invoice> invoices;
  final List<Payment> payments;

  @override
  Widget build(BuildContext context) {
    // Combine and sort chronologically
    final entries = <_LedgerEntry>[];

    for (final inv in invoices) {
      entries.add(_LedgerEntry(
        date: inv.createdAt,
        type: _EntryType.invoice,
        title: inv.title,
        amount: inv.total,
        status: inv.status,
        invoiceId: inv.id,
      ));
    }

    for (final pay in payments) {
      entries.add(_LedgerEntry(
        date: pay.paidOn,
        type: _EntryType.payment,
        title: 'Payment - ${pay.method.name.toUpperCase()}',
        amount: -pay.amount,
        status: null,
        paymentId: pay.id,
        receiptNo: pay.receiptNo,
      ));
    }

    entries.sort((a, b) => a.date.compareTo(b.date));

    // Calculate running balance
    double runningBalance = 0;
    final withBalance = <_LedgerEntryWithBalance>[];
    for (final entry in entries) {
      runningBalance += entry.amount;
      withBalance.add(_LedgerEntryWithBalance(
        entry: entry,
        balance: runningBalance,
      ));
    }

    return ListView.builder(
      itemCount: withBalance.length,
      itemBuilder: (context, i) {
        final item = withBalance[i];
        return _LedgerRow(item: item);
      },
    );
  }
}

class _LedgerEntry {
  const _LedgerEntry({
    required this.date,
    required this.type,
    required this.title,
    required this.amount,
    this.status,
    this.invoiceId,
    this.paymentId,
    this.receiptNo,
  });

  final DateTime date;
  final _EntryType type;
  final String title;
  final double amount;
  final InvoiceStatus? status;
  final String? invoiceId;
  final String? paymentId;
  final String? receiptNo;
}

class _LedgerEntryWithBalance {
  const _LedgerEntryWithBalance({required this.entry, required this.balance});

  final _LedgerEntry entry;
  final double balance;
}

enum _EntryType { invoice, payment }

class _LedgerRow extends StatelessWidget {
  const _LedgerRow({required this.item});

  final _LedgerEntryWithBalance item;

  @override
  Widget build(BuildContext context) {
    final entry = item.entry;
    final isPayment = entry.type == _EntryType.payment;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: isPayment
              ? AppColors.success.withValues(alpha: 0.1)
              : AppColors.primary.withValues(alpha: 0.1),
          child: Icon(
            isPayment ? Icons.arrow_downward : Icons.receipt_long,
            color: isPayment ? AppColors.success : AppColors.primary,
          ),
        ),
        title: Text(
          entry.title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              DateFormat('dd MMM yyyy').format(entry.date),
              style: TextStyle(color: AppColors.mutedText, fontSize: 12),
            ),
            if (entry.receiptNo != null)
              Text(
                'Receipt: ${entry.receiptNo}',
                style: TextStyle(color: AppColors.mutedText, fontSize: 11),
              ),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${entry.amount >= 0 ? '+' : ''}৳${entry.amount.abs().toStringAsFixed(0)}',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: isPayment ? AppColors.success : AppColors.text,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Bal: ৳${item.balance.toStringAsFixed(0)}',
              style: TextStyle(
                fontSize: 11,
                color: AppColors.mutedText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Provider for student invoices.
final _studentInvoicesProvider =
    StreamProvider.family<List<Invoice>, String>((ref, studentId) {
  final repo = ref.watch(feeRepositoryProvider);
  return repo.watchStudentInvoices(studentId);
});

/// Provider for student payments.
final _studentPaymentsProvider =
    StreamProvider.family<List<Payment>, String>((ref, studentId) {
  final repo = ref.watch(feeRepositoryProvider);
  return repo.watchStudentPayments(studentId);
});
