import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../data/settings_repository.dart';
import 'settings_providers.dart';

/// Import/Export screen - students CSV, payments CSV.
class ImportExportScreen extends ConsumerStatefulWidget {
  const ImportExportScreen({super.key});

  @override
  ConsumerState<ImportExportScreen> createState() => _ImportExportScreenState();
}

class _ImportExportScreenState extends ConsumerState<ImportExportScreen> {
  bool _isExporting = false;
  bool _isImporting = false;

  Future<void> _exportStudents() async {
    setState(() => _isExporting = true);
    try {
      final repo = ref.read(settingsRepositoryProvider);
      final file = await repo.exportStudentsCsv();
      if (mounted) {
        await _shareFile(file, 'students');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _exportPayments() async {
    setState(() => _isExporting = true);
    try {
      final repo = ref.read(settingsRepositoryProvider);
      final file = await repo.exportPaymentsCsv();
      if (mounted) {
        await _shareFile(file, 'payments');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _importStudents() async {
    // In a real app, use file_picker to select a CSV file
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('File picker integration needed')),
    );
  }

  Future<void> _importPayments() async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('File picker integration needed')),
    );
  }

  Future<void> _shareFile(File file, String type) async {
    // Use share_plus to share the file
    // await Share.shareXFiles([XFile(file.path)], subject: 'Tuition Mate - $type export');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Exported to: ${file.path}')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Import / Export')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Export section
          _SectionHeader(title: 'Export Data'),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                    child: const Icon(Icons.people, color: AppColors.primary),
                  ),
                  title: const Text('Export Students (CSV)'),
                  subtitle: const Text('All students with guardian info, batches, fee overrides'),
                  trailing: _isExporting
                      ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.chevron_right),
                  onTap: _isExporting ? null : _exportStudents,
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppColors.success.withValues(alpha: 0.1),
                    child: const Icon(Icons.payment, color: AppColors.success),
                  ),
                  title: const Text('Export Payments (CSV)'),
                  subtitle: const Text('All payments with method, date, receipt numbers'),
                  trailing: _isExporting
                      ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.chevron_right),
                  onTap: _isExporting ? null : _exportPayments,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Import section
          _SectionHeader(title: 'Import Data'),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                    child: const Icon(Icons.people, color: AppColors.primary),
                  ),
                  title: const Text('Import Students (CSV)'),
                  subtitle: const Text('Format: id,name,guardian_name,guardian_phone,...'),
                  trailing: _isImporting
                      ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.chevron_right),
                  onTap: _isImporting ? null : _importStudents,
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppColors.success.withValues(alpha: 0.1),
                    child: const Icon(Icons.payment, color: AppColors.success),
                  ),
                  title: const Text('Import Payments (CSV)'),
                  subtitle: const Text('Format: id,student_id,invoice_id,amount,method,...'),
                  trailing: _isImporting
                      ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.chevron_right),
                  onTap: _isImporting ? null : _importPayments,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // CSV format help
          _SectionHeader(title: 'CSV Format Reference'),
          const SizedBox(height: 12),
          Card(
            child: ExpansionTile(
              title: const Text('Students CSV Format'),
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Columns:', style: TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      const Text(
                        'id,name,guardian_name,guardian_phone,student_phone,address,school,class_level,joined_on,status,monthly_fee_override',
                        style: TextStyle(fontFamily: 'monospace', fontSize: 12),
                      ),
                      const SizedBox(height: 12),
                      const Text('Example:', style: TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      const Text(
                        '1,Ayesha Rahman,Mr. Rahman,01712345678,,Dhanmondi,Govt School,Grade 8,2024-01-15,active,2500',
                        style: TextStyle(fontFamily: 'monospace', fontSize: 12, color: AppColors.mutedText),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ExpansionTile(
              title: const Text('Payments CSV Format'),
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Columns:', style: TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      const Text(
                        'id,student_id,invoice_id,amount,method,reference_no,paid_on,note,receipt_no',
                        style: TextStyle(fontFamily: 'monospace', fontSize: 12),
                      ),
                      const SizedBox(height: 12),
                      const Text('Example:', style: TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      const Text(
                        '1,student-1,invoice-1,2500,cash,,2024-01-15T10:30:00,January fee,TM-2024-0001',
                        style: TextStyle(fontFamily: 'monospace', fontSize: 12, color: AppColors.mutedText),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Important notes
          Card(
            color: AppColors.warning.withValues(alpha: 0.1),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.info, color: AppColors.warning),
                      const SizedBox(width: 8),
                      Text('Important', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.warning)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text('• Always backup your data before importing'),
                  const Text('• Import will create new records; it does not update existing ones'),
                  const Text('• Student phone numbers are used to detect duplicates'),
                  const Text('• Payment imports require valid student IDs'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: AppColors.mutedText,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
