import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/ui/components.dart';
import '../domain/fee_entities.dart';
import 'fee_providers.dart';
import 'payment_success_screen.dart';

/// Bottom sheet for recording a payment.
class RecordPaymentSheet extends ConsumerStatefulWidget {
  const RecordPaymentSheet({super.key, this.studentId, this.invoiceId});

  final String? studentId;
  final String? invoiceId;

  @override
  ConsumerState<RecordPaymentSheet> createState() => _RecordPaymentSheetState();
}

class _RecordPaymentSheetState extends ConsumerState<RecordPaymentSheet> {
  String? _selectedStudentId;
  String? _selectedInvoiceId;
  final _amountCtrl = TextEditingController();
  PaymentMethod _method = PaymentMethod.cash;
  final _referenceCtrl = TextEditingController();
  DateTime _paidOn = DateTime.now();
  final _noteCtrl = TextEditingController();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedStudentId = widget.studentId;
    _selectedInvoiceId = widget.invoiceId;
    if (_selectedInvoiceId != null) {
      _prefillAmount();
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _referenceCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _prefillAmount() async {
    if (_selectedInvoiceId == null) return;
    final repo = ref.read(feeRepositoryProvider);
    final invoice = await repo.getInvoice(_selectedInvoiceId!);
    if (invoice != null && mounted) {
      final totalPaid = await repo.getTotalPaidForInvoice(_selectedInvoiceId!);
      final balance = invoice.balance(totalPaid);
      _amountCtrl.text = balance > 0 ? balance.toStringAsFixed(0) : '';
    }
  }

  Future<void> _save() async {
    final amount = double.tryParse(_amountCtrl.text);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Enter a valid amount'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    if (_selectedStudentId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Select a student'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final repo = ref.read(feeRepositoryProvider);
      final paymentId = await repo.recordPayment(
        studentId: _selectedStudentId!,
        invoiceId: _selectedInvoiceId,
        amount: amount,
        method: _method,
        referenceNo: _referenceCtrl.text.trim().isEmpty
            ? null
            : _referenceCtrl.text.trim(),
        paidOn: _paidOn,
        note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
      );

      if (_selectedInvoiceId != null) {
        await repo.recalculateInvoiceStatus(_selectedInvoiceId!);
      }

      if (mounted) {
        Navigator.pop(context);
        _showSuccess(paymentId, amount);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showSuccess(String paymentId, double amount) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PaymentSuccessScreen(
          paymentId: paymentId,
          amount: amount,
          studentId: _selectedStudentId!,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BottomSheetContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const HandleBar(),
          const SizedBox(height: AppSpacing.lg),

          Text(
            'Record Payment',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Student picker
          if (_selectedStudentId == null)
            _StudentPickerField(
              selectedId: _selectedStudentId,
              onSelected: (id) {
                setState(() => _selectedStudentId = id);
                _prefillAmount();
              },
            )
          else
            _SelectedStudentField(
              studentId: _selectedStudentId!,
              onClear: () => setState(() {
                _selectedStudentId = null;
                _selectedInvoiceId = null;
              }),
            ),

          const SizedBox(height: AppSpacing.lg),

          // Invoice display (if selected)
          if (_selectedInvoiceId != null)
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(AppRadii.input),
              ),
              child: Row(
                children: [
                  const Icon(Icons.receipt_long, color: AppColors.primary),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      'Invoice: $_selectedInvoiceId',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: AppSpacing.lg),

          // Amount field with quick chips
          AppTextField(
            controller: _amountCtrl,
            label: 'Amount (৳)',
            prefixText: '৳ ',
            keyboardType: TextInputType.number,
            suffixIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                QuickActionChip(
                  label: 'Full',
                  onTap: () {
                    // TODO: prefill with balance
                  },
                ),
                const SizedBox(width: AppSpacing.sm),
                QuickActionChip(
                  label: 'Half',
                  onTap: () {
                    final current = double.tryParse(_amountCtrl.text) ?? 0;
                    _amountCtrl.text = (current / 2).toStringAsFixed(0);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Payment method
          AppDropdown<PaymentMethod>(
            value: _method,
            items: PaymentMethod.values.map((m) {
              return DropdownMenuItem(
                value: m,
                child: Text(_methodLabel(m)),
              );
            }).toList(),
            label: 'Method',
            onChanged: (v) => setState(() => _method = v!),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Reference number (for digital methods)
          if (_method != PaymentMethod.cash) ...[
            AppTextField(
              controller: _referenceCtrl,
              label: 'Reference / Transaction ID',
              hintText: _methodHint(_method),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],

          // Date picker
          AppDateField(
            label: 'Date',
            value: _paidOn,
            onChanged: (d) => setState(() => _paidOn = d),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Note
          AppTextField(
            controller: _noteCtrl,
            label: 'Note (optional)',
            hintText: 'e.g. Paid via bKash',
            maxLines: 2,
          ),
          const SizedBox(height: AppSpacing.lg),

          // Save button
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: _isSaving ? null : _save,
              child: _isSaving
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Save Payment',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  String _methodLabel(PaymentMethod method) {
    switch (method) {
      case PaymentMethod.cash:
        return 'Cash';
      case PaymentMethod.bKash:
        return 'bKash';
      case PaymentMethod.nagad:
        return 'Nagad';
      case PaymentMethod.bank:
        return 'Bank';
      case PaymentMethod.other:
        return 'Other';
    }
  }

  String _methodHint(PaymentMethod method) {
    switch (method) {
      case PaymentMethod.bKash:
        return 'e.g. BK-123456789';
      case PaymentMethod.nagad:
        return 'e.g. NG-987654321';
      case PaymentMethod.bank:
        return 'e.g. TXN-555666777';
      default:
        return '';
    }
  }
}

/// Quick chip button.
class QuickActionChip extends StatelessWidget {
  const QuickActionChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      label: Text(label, style: const TextStyle(fontSize: 11)),
      onPressed: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 8),
    );
  }
}

/// Placeholder for student picker field.
class _StudentPickerField extends StatelessWidget {
  const _StudentPickerField({required this.selectedId, required this.onSelected});

  final String? selectedId;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        // TODO: show searchable student picker
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Student picker coming soon')),
        );
      },
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Student *',
          hintText: 'Search and select a student',
          suffixIcon: Icon(Icons.search),
        ),
        child: const Text(''),
      ),
    );
  }
}

/// Selected student display field.
class _SelectedStudentField extends StatelessWidget {
  const _SelectedStudentField({required this.studentId, required this.onClear});

  final String studentId;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: 'Student',
        suffixIcon: IconButton(
          icon: const Icon(Icons.close),
          onPressed: onClear,
        ),
      ),
      child: Text(studentId),
    );
  }
}
