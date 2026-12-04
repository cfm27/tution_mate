import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../domain/fee_entities.dart';
import '../domain/fee_engine.dart';
import 'fee_providers.dart';

/// Invoice detail: line items, payments made, balance, void/waive actions.
class InvoiceDetailScreen extends ConsumerWidget {
  const InvoiceDetailScreen({super.key, required this.invoiceId});

  final String invoiceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invoiceAsync = ref.watch(_invoiceProvider(invoiceId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Invoice Detail'),
      ),
      body: invoiceAsync.when(
        data: (invoice) {
          if (invoice == null) {
            return const Center(child: Text('Invoice not found'));
          }
          return _InvoiceDetailContent(invoice: invoice);
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }
}

class _InvoiceDetailContent extends ConsumerWidget {
  const _InvoiceDetailContent({required this.invoice});

  final Invoice invoice;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(feeRepositoryProvider);
    final totalPaid = ref.watch(_totalPaidProvider(invoice.id)).value ?? 0;
    final balance = invoice.balance(totalPaid);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Header card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        invoice.title,
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    _StatusChip(status: invoice.status),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Period: ${FeeEngine.formatPeriod(invoice.periodMonth)}',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.mutedText,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Due: ${DateFormat('dd MMM yyyy').format(invoice.dueDate)}',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.mutedText,
                      ),
                ),
                if (invoice.isVoided) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.danger.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                          color: AppColors.danger.withValues(alpha: 0.2)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'VOIDED',
                          style: TextStyle(
                            color: AppColors.danger,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          invoice.voidReason ?? 'No reason provided',
                          style: const TextStyle(fontSize: 13),
                        ),
                        if (invoice.voidedAt != null)
                          Text(
                            'Voided on ${DateFormat('dd MMM yyyy').format(invoice.voidedAt!)} by ${invoice.voidedBy ?? 'Unknown'}',
                            style: TextStyle(
                              color: AppColors.mutedText,
                              fontSize: 11,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                if (invoice.isWaived) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                          color: AppColors.warning.withValues(alpha: 0.2)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'WAIVED',
                          style: TextStyle(
                            color: AppColors.warning,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          invoice.voidReason ?? 'No reason provided',
                          style: const TextStyle(fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Line items
        SectionHeader(title: 'Line Items', icon: Icons.receipt_long),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _LineRow(label: 'Base Amount', value: invoice.amount),
                const Divider(),
                _LineRow(label: 'Discount', value: -invoice.discount),
                const Divider(),
                _LineRow(label: 'Late Fee', value: invoice.lateFee),
                const Divider(height: 20),
                _LineRow(
                  label: 'Total',
                  value: invoice.total,
                  isBold: true,
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Payments made
        SectionHeader(title: 'Payments Made', icon: Icons.payment),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _LineRow(label: 'Total Paid', value: totalPaid),
                const Divider(),
                _LineRow(
                  label: 'Balance',
                  value: balance,
                  isBold: true,
                  valueColor: balance > 0 ? AppColors.danger : AppColors.success,
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 24),

        // Actions
        if (!invoice.isVoided && !invoice.isWaived) ...[
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton.icon(
              onPressed: () {
                // TODO: record payment for this invoice
              },
              icon: const Icon(Icons.payment),
              label: const Text('Record Payment'),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _showVoidDialog(context, ref),
                  icon: const Icon(Icons.cancel),
                  label: const Text('Void'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _showWaiveDialog(context, ref),
                  icon: const Icon(Icons.money_off),
                  label: const Text('Waive'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.warning,
                  ),
                ),
              ),
            ],
          ),
        ],

        const SizedBox(height: 24),

        // Edit due date
        if (!invoice.isVoided && !invoice.isWaived)
          OutlinedButton.icon(
            onPressed: () {
              // TODO: edit due date
            },
            icon: const Icon(Icons.edit_calendar),
            label: const Text('Edit Due Date'),
          ),
      ],
    );
  }

  void _showVoidDialog(BuildContext context, WidgetRef ref) {
    final reasonCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Void Invoice'),
        content: TextField(
          controller: reasonCtrl,
          decoration: const InputDecoration(
            labelText: 'Reason *',
            hintText: 'Why is this invoice being voided?',
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (reasonCtrl.text.trim().isEmpty) return;
              final repo = ref.read(feeRepositoryProvider);
              final engine = ref.read(feeEngineProvider);
              final voided = engine.voidInvoice(
                invoice: invoice,
                reason: reasonCtrl.text.trim(),
                voidedBy: 'Teacher',
              );
              await repo.updateInvoice(voided);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
            ),
            child: const Text('Void'),
          ),
        ],
      ),
    );
  }

  void _showWaiveDialog(BuildContext context, WidgetRef ref) {
    final reasonCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Waive Invoice'),
        content: TextField(
          controller: reasonCtrl,
          decoration: const InputDecoration(
            labelText: 'Reason *',
            hintText: 'Why is this invoice being waived?',
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (reasonCtrl.text.trim().isEmpty) return;
              final repo = ref.read(feeRepositoryProvider);
              final engine = ref.read(feeEngineProvider);
              final waived = engine.waiveInvoice(
                invoice: invoice,
                reason: reasonCtrl.text.trim(),
                voidedBy: 'Teacher',
              );
              await repo.updateInvoice(waived);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.warning,
            ),
            child: const Text('Waive'),
          ),
        ],
      ),
    );
  }
}

class _LineRow extends StatelessWidget {
  const _LineRow({
    required this.label,
    required this.value,
    this.isBold = false,
    this.valueColor,
  });

  final String label;
  final double value;
  final bool isBold;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isBold ? 16 : 14,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.normal,
          ),
        ),
        Text(
          '৳${value.toStringAsFixed(0)}',
          style: TextStyle(
            fontSize: isBold ? 16 : 14,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.normal,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final InvoiceStatus status;

  @override
  Widget build(BuildContext context) {
    final data = _chipData(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: data.color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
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

  _ChipData _chipData(InvoiceStatus status) {
    switch (status) {
      case InvoiceStatus.paid:
        return const _ChipData('Paid', AppColors.success);
      case InvoiceStatus.partial:
        return const _ChipData('Partial', AppColors.warning);
      case InvoiceStatus.unpaid:
        return const _ChipData('Due', AppColors.danger);
      case InvoiceStatus.waived:
        return const _ChipData('Waived', AppColors.mutedText);
      case InvoiceStatus.voided:
        return const _ChipData('Voided', AppColors.mutedText);
    }
  }
}

class _ChipData {
  const _ChipData(this.label, this.color);
  final String label;
  final Color color;
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primary, size: 20),
        const SizedBox(width: 8),
        Text(
          title,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
      ],
    );
  }
}

/// Provider for a single invoice.
final _invoiceProvider = FutureProvider.family<Invoice?, String>((ref, id) {
  final repo = ref.watch(feeRepositoryProvider);
  return repo.getInvoice(id);
});

/// Provider for total paid on an invoice.
final _totalPaidProvider = FutureProvider.family<double, String>((ref, id) {
  final repo = ref.watch(feeRepositoryProvider);
  return repo.getTotalPaidForInvoice(id);
});
