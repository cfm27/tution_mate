import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../data/batch_repository.dart';
import '../domain/batch_entity.dart';
import 'batch_providers.dart';

class BatchFormScreen extends ConsumerStatefulWidget {
  const BatchFormScreen({super.key, this.batchId});

  final String? batchId;

  @override
  ConsumerState<BatchFormScreen> createState() => _BatchFormScreenState();
}

class _BatchFormScreenState extends ConsumerState<BatchFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _subjectCtrl = TextEditingController();
  final _classLevelCtrl = TextEditingController();
  final _startTimeCtrl = TextEditingController();
  final _endTimeCtrl = TextEditingController();
  final _feeCtrl = TextEditingController();

  final List<String> _scheduleDays = [];
  bool _isActive = true;

  static const _days = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday',
  ];

  @override
  void initState() {
    super.initState();
    final notifier = ref.read(batchFormProvider.notifier);
    if (widget.batchId != null) {
      // Load existing batch
      ref.watch(batchRepositoryProvider).getBatch(widget.batchId!).then((b) {
        if (b != null && mounted) {
          notifier.load(b);
          _nameCtrl.text = b.name;
          _subjectCtrl.text = b.subject ?? '';
          _classLevelCtrl.text = b.classLevel ?? '';
          _scheduleDays.assignAll(b.scheduleDays);
          _startTimeCtrl.text = b.startTime ?? '';
          _endTimeCtrl.text = b.endTime ?? '';
          _feeCtrl.text = b.defaultMonthlyFee.toStringAsFixed(0);
          _isActive = b.isActive;
          setState(() {});
        }
      });
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _subjectCtrl.dispose();
    _classLevelCtrl.dispose();
    _startTimeCtrl.dispose();
    _endTimeCtrl.dispose();
    _feeCtrl.dispose();
    super.dispose();
  }

  void _save() async {
    if (!_formKey.currentState!.validate()) return;
    final fee = double.tryParse(_feeCtrl.text) ?? 0;
    await ref.read(batchFormProvider.notifier).save(
          name: _nameCtrl.text.trim(),
          subject: _subjectCtrl.text.trim().isEmpty
              ? null
              : _subjectCtrl.text.trim(),
          classLevel: _classLevelCtrl.text.trim().isEmpty
              ? null
              : _classLevelCtrl.text.trim(),
          scheduleDays: List.from(_scheduleDays),
          startTime: _startTimeCtrl.text.trim().isEmpty
              ? null
              : _startTimeCtrl.text.trim(),
          endTime: _endTimeCtrl.text.trim().isEmpty
              ? null
              : _endTimeCtrl.text.trim(),
          defaultMonthlyFee: fee,
          isActive: _isActive,
        );
    if (mounted) context.pop();
  }

  void _toggleDay(String day) {
    setState(() {
      if (_scheduleDays.contains(day)) {
        _scheduleDays.remove(day);
      } else {
        _scheduleDays.add(day);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.batchId == null ? 'New Batch' : 'Edit Batch'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            // Batch name
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Batch name *',
                hintText: 'e.g. Grade 8 - Section A',
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'Batch name is required';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Subject
            TextFormField(
              controller: _subjectCtrl,
              decoration: const InputDecoration(
                labelText: 'Subject',
                hintText: 'e.g. Mathematics',
              ),
            ),
            const SizedBox(height: 16),

            // Class level
            TextFormField(
              controller: _classLevelCtrl,
              decoration: const InputDecoration(
                labelText: 'Class level',
                hintText: 'e.g. 8th Grade',
              ),
            ),
            const SizedBox(height: 16),

            // Schedule days
            const Text('Schedule Days', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _days.map((day) {
                final selected = _scheduleDays.contains(day);
                return FilterChip(
                  selected: selected,
                  label: Text(day.substring(0, 3)),
                  onSelected: (_) => _toggleDay(day),
                  backgroundColor: AppColors.surface,
                  selectedColor: AppColors.primary.withValues(alpha: 0.1),
                  checkmarkColor: AppColors.primary,
                  labelStyle: TextStyle(
                    color: selected ? AppColors.primary : AppColors.mutedText,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // Start time
            _TimeField(
              controller: _startTimeCtrl,
              label: 'Start Time',
              hint: 'e.g. 04:00 PM',
            ),
            const SizedBox(height: 16),

            // End time
            _TimeField(
              controller: _endTimeCtrl,
              label: 'End Time',
              hint: 'e.g. 05:30 PM',
            ),
            const SizedBox(height: 16),

            // Default monthly fee
            TextFormField(
              controller: _feeCtrl,
              decoration: const InputDecoration(
                labelText: 'Default Monthly Fee (৳)',
                prefixText: '৳ ',
              ),
              keyboardType: TextInputType.number,
              validator: (v) {
                if (v == null || v.isEmpty) return 'Enter a fee';
                if (double.tryParse(v) == null) return 'Invalid number';
                return null;
              },
            ),
            const SizedBox(height: 24),

            // Active toggle
            SwitchListTile(
              title: const Text('Active batch'),
              subtitle: const Text('Inactive batches are archived'),
              value: _isActive,
              onChanged: (v) => setState(() => _isActive = v),
              controlAffinity: ListTileControlAffinity.leading,
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: _save,
            child: const Text('Save Batch'),
          ),
        ),
      ),
    );
  }
}

class _TimeField extends StatelessWidget {
  const _TimeField({
    required this.controller,
    required this.label,
    required this.hint,
  });

  final TextEditingController controller;
  final String label;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        suffixIcon: const Icon(Icons.access_time),
      ),
      onTap: () async {
        final time = await showTimePicker(
          context: context,
          initialTime: TimeOfDay.now(),
        );
        if (time != null) {
          controller.text = '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
        }
      },
      readOnly: true,
    );
  }
}
