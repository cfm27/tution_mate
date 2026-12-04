import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/app_colors.dart';
import '../../fees/data/receipt_service.dart';
import '../data/attendance_repository.dart';
import '../domain/attendance_entities.dart';
import 'attendance_providers.dart';

/// Attendance reports screen: low attendance + batch monthly sheet.
class AttendanceReportsScreen extends ConsumerStatefulWidget {
  const AttendanceReportsScreen({super.key});

  @override
  ConsumerState<AttendanceReportsScreen> createState() =>
      _AttendanceReportsScreenState();
}

class _AttendanceReportsScreenState extends ConsumerState<AttendanceReportsScreen> {
  String? _selectedBatchId;
  int _selectedYear = DateTime.now().year;
  int _selectedMonth = DateTime.now().month;
  double _threshold = 75.0;

  @override
  Widget build(BuildContext context) {
    final batchesAsync = ref.watch(activeBatchesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Attendance Reports'),
      ),
      body: Column(
        children: [
          // Filters
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                batchesAsync.when(
                  data: (batches) {
                    return DropdownButtonFormField<String>(
                      value: _selectedBatchId,
                      decoration: const InputDecoration(
                        labelText: 'Batch',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        const DropdownMenuItem(
                            value: null, child: Text('Select batch')),
                        ...batches.map((b) => DropdownMenuItem(
                            value: b.id, child: Text(b.name))),
                      ],
                      onChanged: (v) => setState(() => _selectedBatchId = v),
                    );
                  },
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (_, __) => const Text('Error loading batches'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        value: _selectedYear,
                        decoration: const InputDecoration(
                          labelText: 'Year',
                          border: OutlineInputBorder(),
                        ),
                        items: List.generate(5, (i) {
                          final year = DateTime.now().year - i;
                          return DropdownMenuItem(
                            value: year,
                            child: Text('$year'),
                          );
                        }),
                        onChanged: (v) =>
                            setState(() => _selectedYear = v!),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        value: _selectedMonth,
                        decoration: const InputDecoration(
                          labelText: 'Month',
                          border: OutlineInputBorder(),
                        ),
                        items: List.generate(12, (i) {
                          final month = i + 1;
                          return DropdownMenuItem(
                            value: month,
                            child: Text(DateFormat('MMMM')
                                .format(DateTime(2000, month, 1))),
                          );
                        }),
                        onChanged: (v) =>
                            setState(() => _selectedMonth = v!),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Slider(
                  value: _threshold,
                  min: 50,
                  max: 95,
                  divisions: 9,
                  label: '${_threshold.toInt()}%',
                  onChanged: (v) => setState(() => _threshold = v),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Low attendance threshold: ${_threshold.toInt()}%'),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Low attendance section
          if (_selectedBatchId != null) ...[
            _SectionHeader(
              title: 'Low Attendance Students (< ${_threshold.toInt()}%)',
              icon: Icons.warning_amber,
            ),
            Expanded(
              child: _LowAttendanceList(
                batchId: _selectedBatchId!,
                year: _selectedYear,
                month: _selectedMonth,
                threshold: _threshold,
              ),
            ),

            const SizedBox(height: 8),

            // Export section
            _SectionHeader(
              title: 'Export Attendance Sheet',
              icon: Icons.download,
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _exportCSV(),
                          icon: const Icon(Icons.table_chart),
                          label: const Text('Export CSV'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _exportPDF(),
                          icon: const Icon(Icons.picture_as_pdf),
                          label: const Text('Export PDF'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _exportCSV() async {
    if (_selectedBatchId == null) return;

    final repo = ref.read(attendanceRepositoryProvider);
    final rows = await repo.getAttendanceSheetForBatch(
      _selectedBatchId!,
      _selectedYear,
      _selectedMonth,
    );

    final batch = await repo._db.select(repo._db.batches)
      ..where((b) => b.id.equals(_selectedBatchId!));
    final batchRow = await batch.getSingleOrNull();
    final batchName = batchRow?.name ?? 'Unknown';

    final csv = _generateCSV(rows, batchName);
    await _shareCSV(csv, batchName);
  }

  Future<void> _exportPDF() async {
    if (_selectedBatchId == null) return;

    final repo = ref.read(attendanceRepositoryProvider);
    final rows = await repo.getAttendanceSheetForBatch(
      _selectedBatchId!,
      _selectedYear,
      _selectedMonth,
    );

    final batch = await repo._db.select(repo._db.batches)
      ..where((b) => b.id.equals(_selectedBatchId!));
    final batchRow = await batch.getSingleOrNull();
    final batchName = batchRow?.name ?? 'Unknown';

    final pdf = await _generatePDF(rows, batchName);
    await _sharePDF(pdf, batchName);
  }

  String _generateCSV(List<AttendanceSheetRow> rows, String batchName) {
    final buffer = StringBuffer();

    // Header
    buffer.writeln('Attendance Sheet - $batchName');
    buffer.writeln('Month: ${DateFormat('MMMM yyyy').format(DateTime(_selectedYear, _selectedMonth))}');
    buffer.writeln('');

    // Column headers
    final dates = rows.isNotEmpty ? rows.first.dates : [];
    buffer.write('Student');
    for (final date in dates) {
      buffer.write(',${DateFormat('dd/MM').format(date)}');
    }
    buffer.writeln('');

    // Data rows
    for (final row in rows) {
      buffer.write(row.studentName);
      for (final date in dates) {
        final status = row.dailyStatus[date] ?? AttendanceStatus.absent;
        buffer.write(',${status.name.toUpperCase()}');
      }
      buffer.writeln('');
    }

    return buffer.toString();
  }

  Future<void> _shareCSV(String csv, String batchName) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/attendance_${batchName}_${_selectedYear}_${_selectedMonth}.csv');
    await file.writeAsString(csv);

    await Share.shareXFiles(
      [XFile(file.path)],
      subject: 'Attendance Sheet - $batchName',
      text: 'Monthly attendance sheet for ${DateFormat('MMMM yyyy').format(DateTime(_selectedYear, _selectedMonth))}',
    );
  }

  Future<Uint8List> _generatePDF(List<AttendanceSheetRow> rows, String batchName) async {
    final receiptService = ReceiptService();
    // Reuse the PDF generation approach from ReceiptService
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4.landscape,
        build: (context) {
          return pw.Column(
            children: [
              pw.Text(
                'Attendance Sheet - $batchName',
                style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                'Month: ${DateFormat('MMMM yyyy').format(DateTime(_selectedYear, _selectedMonth))}',
                style: const pw.TextStyle(fontSize: 12),
              ),
              pw.SizedBox(height: 16),
              _buildPDFTable(rows),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  pw.Widget _buildPDFTable(List<AttendanceSheetRow> rows) {
    final dates = rows.isNotEmpty ? rows.first.dates : [];

    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300),
      children: [
        // Header row
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.indigo100),
          children: [
            pw.Padding(
              padding: const pw.EdgeInsets.all(4),
              child: pw.Text('Student', style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9)),
            ),
            ...dates.map((date) => pw.Padding(
              padding: const pw.EdgeInsets.all(4),
              child: pw.Text(
                DateFormat('dd/MM').format(date),
                style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
                textAlign: pw.TextAlign.center,
              ),
            )),
          ],
        ),
        // Data rows
        ...rows.map((row) => pw.TableRow(
          children: [
            pw.Padding(
              padding: const pw.EdgeInsets.all(4),
              child: pw.Text(row.studentName, style: const pw.TextStyle(fontSize: 9)),
            ),
            ...dates.map((date) {
              final status = row.dailyStatus[date] ?? AttendanceStatus.absent;
              return pw.Padding(
                padding: const pw.EdgeInsets.all(4),
                child: pw.Text(
                  status.statusShort,
                  style: const pw.TextStyle(fontSize: 9),
                  textAlign: pw.TextAlign.center,
                ),
              );
            }),
          ],
        )),
      ],
    );
  }

  Future<void> _sharePDF(Uint8List pdf, String batchName) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/attendance_${batchName}_${_selectedYear}_${_selectedMonth}.pdf');
    await file.writeAsBytes(pdf);

    await Share.shareXFiles(
      [XFile(file.path)],
      subject: 'Attendance Sheet - $batchName',
      text: 'Monthly attendance sheet for ${DateFormat('MMMM yyyy').format(DateTime(_selectedYear, _selectedMonth))}',
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 20),
          const SizedBox(width: 8),
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}

class _LowAttendanceList extends ConsumerWidget {
  const _LowAttendanceList({
    required this.batchId,
    required this.year,
    required this.month,
    required this.threshold,
  });

  final String batchId;
  final int year;
  final int month;
  final double threshold;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final studentsAsync = ref.watch(lowAttendanceProvider((
      batchId: batchId,
      year: year,
      month: month,
      threshold: threshold,
    )));

    return studentsAsync.when(
      data: (students) {
        if (students.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.check_circle, size: 64, color: AppColors.success),
                const SizedBox(height: 16),
                Text('All students above ${threshold.toInt()}%!',
                    style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
          );
        }

        return ListView.builder(
          itemCount: students.length,
          itemBuilder: (context, i) {
            final s = students[i];
            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppColors.danger.withValues(alpha: 0.1),
                  child: Text(
                    '${s.percentage.toStringAsFixed(1)}%',
                    style: const TextStyle(
                      color: AppColors.danger,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
                title: Text(s.studentName, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text('Missed ${s.classesMissed} classes'),
                trailing: Text(
                  '${s.percentage.toStringAsFixed(1)}%',
                  style: const TextStyle(
                    color: AppColors.danger,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }
}
