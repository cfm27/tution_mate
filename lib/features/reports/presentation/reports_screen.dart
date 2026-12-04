import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'dart:typed_data';

import '../../../core/theme/app_colors.dart';
import '../../fees/data/receipt_service.dart';
import '../data/report_repository.dart';
import '../domain/report_entities.dart';
import 'report_providers.dart';

/// Reports center screen (More > Reports).
class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  ReportDateRange _dateRange = ReportDateRange(
    start: DateTime(DateTime.now().year, DateTime.now().month - 5, 1),
    end: DateTime.now(),
  );

  ReportType _selectedType = ReportType.monthlyCollection;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports'),
      ),
      body: Column(
        children: [
          // Date range picker
          _DateRangePicker(
            range: _dateRange,
            onChanged: (r) => setState(() => _dateRange = r),
          ),

          // Report type tabs
          _ReportTypeTabs(
            selected: _selectedType,
            onChanged: (t) => setState(() => _selectedType = t),
          ),

          // Report content
          Expanded(
            child: _ReportContent(
              type: _selectedType,
              range: _dateRange,
            ),
          ),

          // Export buttons
          _ExportButtons(
            type: _selectedType,
            range: _dateRange,
            onExportCSV: _exportCSV,
            onExportPDF: _exportPDF,
          ),
        ],
      ),
    );
  }

  Future<void> _exportCSV() async {
    final repo = ref.read(reportRepositoryProvider);
    String csv = '';

    switch (_selectedType) {
      case ReportType.monthlyCollection:
        final data = await repo.getMonthlyCollectionReport(_dateRange);
        csv = _monthlyCollectionCSV(data);
        break;
      case ReportType.outstandingDues:
        final data = await repo.getOutstandingDuesAging();
        csv = _agingCSV(data);
        break;
      case ReportType.batchWiseIncome:
        final data = await repo.getBatchIncomeReport(_dateRange);
        csv = _batchIncomeCSV(data);
        break;
      case ReportType.paymentMethodBreakdown:
        final data = await repo.getPaymentMethodBreakdown(_dateRange);
        csv = _paymentMethodCSV(data);
        break;
      case ReportType.studentStatements:
        // Not applicable for bulk CSV
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Select a student for statement export')),
        );
        return;
      case ReportType.annualSummary:
        final data = await repo.getAnnualSummary(_dateRange.end.year);
        csv = _annualCSV(data);
        break;
      case ReportType.expensesProfit:
        final profit = await repo.getProfitSummary(_dateRange);
        final expenses = await repo.getExpenseBreakdown(_dateRange);
        csv = _profitCSV(profit, expenses);
        break;
    }

    await _shareCSV(csv, _selectedType.name);
  }

  Future<void> _exportPDF() async {
    final repo = ref.read(reportRepositoryProvider);
    Uint8List pdf;

    switch (_selectedType) {
      case ReportType.monthlyCollection:
        final data = await repo.getMonthlyCollectionReport(_dateRange);
        pdf = _monthlyCollectionPDF(data);
        break;
      case ReportType.outstandingDues:
        final data = await repo.getOutstandingDuesAging();
        pdf = _agingPDF(data);
        break;
      case ReportType.batchWiseIncome:
        final data = await repo.getBatchIncomeReport(_dateRange);
        pdf = _batchIncomePDF(data);
        break;
      case ReportType.paymentMethodBreakdown:
        final data = await repo.getPaymentMethodBreakdown(_dateRange);
        pdf = _paymentMethodPDF(data);
        break;
      case ReportType.studentStatements:
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Select a student for statement export')),
        );
        return;
      case ReportType.annualSummary:
        final data = await repo.getAnnualSummary(_dateRange.end.year);
        pdf = _annualPDF(data);
        break;
      case ReportType.expensesProfit:
        final profit = await repo.getProfitSummary(_dateRange);
        final expenses = await repo.getExpenseBreakdown(_dateRange);
        pdf = _profitPDF(profit, expenses);
        break;
    }

    await _sharePDF(pdf, _selectedType.name);
  }

  String _monthlyCollectionCSV(List<MonthlyIncome> data) {
    final buf = StringBuffer();
    buf.writeln('Period,Collected,Expected,Invoices,Collection %');
    for (final d in data) {
      final rate = d.expected > 0 ? (d.amount / d.expected * 100).toStringAsFixed(1) : '0';
      buf.writeln('${d.period},${d.amount.toStringAsFixed(2)},${d.expected.toStringAsFixed(2)},${d.invoiceCount},$rate%');
    }
    return buf.toString();
  }

  String _agingCSV(List<AgingBucket> data) {
    final buf = StringBuffer();
    buf.writeln('Bucket,Amount,Count');
    for (final d in data) {
      buf.writeln('${d.label},${d.amount.toStringAsFixed(2)},${d.count}');
    }
    return buf.toString();
  }

  String _batchIncomeCSV(List<BatchIncomeSummary> data) {
    final buf = StringBuffer();
    buf.writeln('Batch,Collected,Expected,Students,Collection %');
    for (final d in data) {
      final rate = (d.collectionRate * 100).toStringAsFixed(1);
      buf.writeln('${d.batchName},${d.collected.toStringAsFixed(2)},${d.expected.toStringAsFixed(2)},${d.studentCount},$rate%');
    }
    return buf.toString();
  }

  String _paymentMethodCSV(List<PaymentMethodBreakdown> data) {
    final buf = StringBuffer();
    buf.writeln('Method,Amount,Count,Percentage');
    for (final d in data) {
      buf.writeln('${d.method},${d.amount.toStringAsFixed(2)},${d.count},${(d.percentage * 100).toStringAsFixed(1)}%');
    }
    return buf.toString();
  }

  String _annualCSV(AnnualSummary data) {
    final buf = StringBuffer();
    buf.writeln('Year,${data.year}');
    buf.writeln('Total Income,${data.totalIncome.toStringAsFixed(2)}');
    buf.writeln('Total Expenses,${data.totalExpenses.toStringAsFixed(2)}');
    buf.writeln('Net Profit,${data.netProfit.toStringAsFixed(2)}');
    buf.writeln('Profit Margin,${(data.profitMargin * 100).toStringAsFixed(1)}%');
    buf.writeln('');
    buf.writeln('Month,Income,Expected,Invoices');
    for (final m in data.monthlyBreakdown) {
      buf.writeln('${m.period},${m.amount.toStringAsFixed(2)},${m.expected.toStringAsFixed(2)},${m.invoiceCount}');
    }
    return buf.toString();
  }

  String _profitCSV(ProfitSummary profit, List<ExpenseSummary> expenses) {
    final buf = StringBuffer();
    buf.writeln('Total Income,${profit.totalIncome.toStringAsFixed(2)}');
    buf.writeln('Total Expenses,${profit.totalExpenses.toStringAsFixed(2)}');
    buf.writeln('Net Profit,${profit.netProfit.toStringAsFixed(2)}');
    buf.writeln('Profit Margin,${(profit.profitMargin * 100).toStringAsFixed(1)}%');
    buf.writeln('');
    buf.writeln('Category,Amount,Count');
    for (final e in expenses) {
      buf.writeln('${e.category},${e.amount.toStringAsFixed(2)},${e.count}');
    }
    return buf.toString();
  }

  Future<void> _shareCSV(String csv, String filename) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$filename.csv');
    await file.writeAsString(csv);

    await Share.shareXFiles(
      [XFile(file.path)],
      subject: 'Tuition Mate - $filename Report',
      text: 'Report generated on ${DateFormat('dd MMM yyyy').format(DateTime.now())}',
    );
  }

  Future<Uint8List> _monthlyCollectionPDF(List<MonthlyIncome> data) async {
    return _generateReportPDF(
      title: 'Monthly Collection Report',
      subtitle: 'Period: ${_dateRange.label}',
      columns: ['Period', 'Collected', 'Expected', 'Invoices', 'Rate'],
      rows: data.map((d) => [
        d.period,
        '৳${d.amount.toStringAsFixed(2)}',
        '৳${d.expected.toStringAsFixed(2)}',
        '${d.invoiceCount}',
        d.expected > 0 ? '${(d.amount / d.expected * 100).toStringAsFixed(1)}%' : '0%',
      ]).toList(),
    );
  }

  Future<Uint8List> _agingPDF(List<AgingBucket> data) async {
    return _generateReportPDF(
      title: 'Outstanding Dues Aging',
      subtitle: 'As of ${DateFormat('dd MMM yyyy').format(DateTime.now())}',
      columns: ['Bucket', 'Amount', 'Count'],
      rows: data.map((d) => [
        d.label,
        '৳${d.amount.toStringAsFixed(2)}',
        '${d.count}',
      ]).toList(),
    );
  }

  Future<Uint8List> _batchIncomePDF(List<BatchIncomeSummary> data) async {
    return _generateReportPDF(
      title: 'Batch-wise Income',
      subtitle: 'Period: ${_dateRange.label}',
      columns: ['Batch', 'Collected', 'Expected', 'Students', 'Rate'],
      rows: data.map((d) => [
        d.batchName,
        '৳${d.collected.toStringAsFixed(2)}',
        '৳${d.expected.toStringAsFixed(2)}',
        '${d.studentCount}',
        '${(d.collectionRate * 100).toStringAsFixed(1)}%',
      ]).toList(),
    );
  }

  Future<Uint8List> _paymentMethodPDF(List<PaymentMethodBreakdown> data) async {
    return _generateReportPDF(
      title: 'Payment Method Breakdown',
      subtitle: 'Period: ${_dateRange.label}',
      columns: ['Method', 'Amount', 'Count', 'Percentage'],
      rows: data.map((d) => [
        d.method,
        '৳${d.amount.toStringAsFixed(2)}',
        '${d.count}',
        '${(d.percentage * 100).toStringAsFixed(1)}%',
      ]).toList(),
    );
  }

  Future<Uint8List> _annualPDF(AnnualSummary data) async {
    // For annual summary, we'll create a simpler PDF with key metrics
    final pdf = pw.Document();
    pdf.addPage(
      pw.Page(
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text('Annual Summary - ${data.year}',
                style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 16),
            _buildPDFSummaryRow('Total Income', '৳${data.totalIncome.toStringAsFixed(2)}'),
            _buildPDFSummaryRow('Total Expenses', '৳${data.totalExpenses.toStringAsFixed(2)}'),
            _buildPDFSummaryRow('Net Profit', '৳${data.netProfit.toStringAsFixed(2)}'),
            _buildPDFSummaryRow('Profit Margin', '${(data.profitMargin * 100).toStringAsFixed(1)}%'),
            pw.SizedBox(height: 24),
            pw.Text('Monthly Breakdown',
                style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 8),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300),
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.indigo100),
                  children: ['Month', 'Collected', 'Expected', 'Invoices']
                      .map((h) => pw.Padding(
                            padding: const pw.EdgeInsets.all(8),
                            child: pw.Text(h, style: const pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                          ))
                      .toList(),
                ),
                ...data.monthlyBreakdown.map((m) => pw.TableRow(
                      children: [
                        m.period,
                        '৳${m.amount.toStringAsFixed(2)}',
                        '৳${m.expected.toStringAsFixed(2)}',
                        '${m.invoiceCount}',
                      ].map((c) => pw.Padding(
                            padding: const pw.EdgeInsets.all(8),
                            child: pw.Text(c),
                          ))
                      .toList(),
                    )),
              ],
            ),
          ],
        ),
    );
    return pdf.save();
  }

  Future<Uint8List> _profitPDF(ProfitSummary profit, List<ExpenseSummary> expenses) async {
    final pdf = pw.Document();
    pdf.addPage(
      pw.Page(
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text('Profit & Loss Statement',
                style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
            pw.Text('Period: ${_dateRange.label}', style: const pw.TextStyle(fontSize: 12)),
            pw.SizedBox(height: 16),
            _buildPDFSummaryRow('Total Income', '৳${profit.totalIncome.toStringAsFixed(2)}'),
            _buildPDFSummaryRow('Total Expenses', '৳${profit.totalExpenses.toStringAsFixed(2)}'),
            _buildPDFSummaryRow('Net Profit', '৳${profit.netProfit.toStringAsFixed(2)}'),
            _buildPDFSummaryRow('Profit Margin', '${(profit.profitMargin * 100).toStringAsFixed(1)}%'),
            pw.SizedBox(height: 24),
            pw.Text('Expense Breakdown',
                style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 8),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300),
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.indigo100),
                  children: ['Category', 'Amount', 'Count']
                      .map((h) => pw.Padding(
                            padding: const pw.EdgeInsets.all(8),
                            child: pw.Text(h, style: const pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                          ))
                      .toList(),
                ),
                ...expenses.map((e) => pw.TableRow(
                      children: [
                        e.category,
                        '৳${e.amount.toStringAsFixed(2)}',
                        '${e.count}',
                      ].map((c) => pw.Padding(
                            padding: const pw.EdgeInsets.all(8),
                            child: pw.Text(c),
                          ))
                      .toList(),
                    )),
              ],
            ),
          ],
        ),
    );
    return pdf.save();
  }

  pw.Widget _buildPDFSummaryRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 4),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: const pw.TextStyle(fontSize: 14)),
          pw.Text(value, style: const pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
        ],
      ),
    );
  }

  Future<Uint8List> _generateReportPDF({
    required String title,
    required String subtitle,
    required List<String> columns,
    required List<List<String>> rows,
  }) async {
    final pdf = pw.Document();
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4.landscape,
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(title, style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
            pw.Text(subtitle, style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey600)),
            pw.SizedBox(height: 16),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300),
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.indigo100),
                  children: columns
                      .map((h) => pw.Padding(
                            padding: const pw.EdgeInsets.all(8),
                            child: pw.Text(h, style: const pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                          ))
                      .toList(),
                ),
                ...rows.map((row) => pw.TableRow(
                      children: row
                          .map((c) => pw.Padding(
                                padding: const pw.EdgeInsets.all(8),
                                child: pw.Text(c),
                              ))
                          .toList(),
                    )),
              ],
            ),
          ],
        ),
    );
    return pdf.save();
  }

  Future<void> _sharePDF(Uint8List pdf, String filename) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$filename.pdf');
    await file.writeAsBytes(pdf);

    await Share.shareXFiles(
      [XFile(file.path)],
      subject: 'Tuition Mate - $filename Report',
      text: 'Report generated on ${DateFormat('dd MMM yyyy').format(DateTime.now())}',
    );
  }
}

/// Date range picker widget.
class _DateRangePicker extends ConsumerWidget {
  const _DateRangePicker({required this.range, required this.onChanged});

  final ReportDateRange range;
  final ValueChanged<ReportDateRange> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: () => _pickDate(context, true),
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'From',
                  border: OutlineInputBorder(),
                  suffixIcon: Icon(Icons.calendar_today),
                ),
                child: Text(range.label.split(' - ')[0]),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: InkWell(
              onTap: () => _pickDate(context, false),
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'To',
                  border: OutlineInputBorder(),
                  suffixIcon: Icon(Icons.calendar_today),
                ),
                child: Text(range.label.split(' - ')[1]),
              ),
            ),
          ),
          const SizedBox(width: 12),
          ElevatedButton.icon(
            onPressed: () {
              onChanged(ReportDateRange(
                start: DateTime(DateTime.now().year, DateTime.now().month - 5, 1),
                end: DateTime.now(),
              ));
            },
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Last 6 Months'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      );
    }

  Future<void> _pickDate(BuildContext context, bool isStart) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isStart ? range.start : range.end,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      onChanged(ReportDateRange(
        start: isStart ? picked : range.start,
        end: isStart ? range.end : picked,
      ));
    }
  }
}

/// Report type tabs.
class _ReportTypeTabs extends StatelessWidget {
  const _ReportTypeTabs({required this.selected, required this.onChanged});

  final ReportType selected;
  final ValueChanged<ReportType> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: ReportType.values.map((type) {
            final isSelected = selected == type;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilterChip(
                selected: isSelected,
                label: Text(_label(type)),
                onSelected: (_) => onChanged(type),
                backgroundColor: AppColors.background,
                selectedColor: AppColors.primary.withValues(alpha: 0.1),
                checkmarkColor: AppColors.primary,
                labelStyle: TextStyle(
                  color: isSelected ? AppColors.primary : AppColors.mutedText,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  String _label(ReportType type) {
    switch (type) {
      case ReportType.monthlyCollection:
        return 'Monthly Collection';
      case ReportType.outstandingDues:
        return 'Outstanding Dues';
      case ReportType.batchWiseIncome:
        return 'Batch Income';
      case ReportType.paymentMethodBreakdown:
        return 'Payment Methods';
      case ReportType.studentStatements:
        return 'Student Statements';
      case ReportType.annualSummary:
        return 'Annual Summary';
      case ReportType.expensesProfit:
        return 'Profit & Loss';
    }
  }
}

/// Report content area.
class _ReportContent extends ConsumerWidget {
  const _ReportContent({required this.type, required this.range});

  final ReportType type;
  final ReportDateRange range;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    switch (type) {
      case ReportType.monthlyCollection:
        return _MonthlyCollectionReport(range: range);
      case ReportType.outstandingDues:
        return _OutstandingDuesReport();
      case ReportType.batchWiseIncome:
        return _BatchIncomeReport(range: range);
      case ReportType.paymentMethodBreakdown:
        return _PaymentMethodReport(range: range);
      case ReportType.studentStatements:
        return _StudentStatementsReport();
      case ReportType.annualSummary:
        return _AnnualSummaryReport(year: range.end.year);
      case ReportType.expensesProfit:
        return _ProfitLossReport(range: range);
    }
  }
}

/// Export buttons.
class _ExportButtons extends StatelessWidget {
  const _ExportButtons({
    required this.type,
    required this.range,
    required this.onExportCSV,
    required this.onExportPDF,
  });

  final ReportType type;
  final ReportDateRange range;
  final VoidCallback onExportCSV;
  final VoidCallback onExportPDF;

  @override
  Widget build(BuildContext context) {
    if (type == ReportType.studentStatements) {
      return Container(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => context.go('/students'),
                icon: const Icon(Icons.people),
                label: const Text('Select Student'),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: onExportCSV,
              icon: const Icon(Icons.table_chart),
              label: const Text('Export CSV'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: onExportPDF,
              icon: const Icon(Icons.picture_as_pdf),
              label: const Text('Export PDF'),
            ),
          ),
        ],
      );
    }
  }
}

/// Monthly collection report widget.
class _MonthlyCollectionReport extends ConsumerWidget {
  const _MonthlyCollectionReport({required this.range});

  final ReportDateRange range;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dataAsync = ref.watch(monthlyCollectionReportProvider(range));

    return dataAsync.when(
      data: (data) {
        if (data.isEmpty) {
          return const Center(child: Text('No data for this period'));
        }
        return ListView.builder(
          itemCount: data.length,
          itemBuilder: (context, i) {
            final d = data[i];
            final rate = d.expected > 0 ? d.amount / d.expected : 0;
            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: rate >= 1 ? AppColors.success.withValues(alpha: 0.1)
                      : rate >= 0.8 ? AppColors.warning.withValues(alpha: 0.1)
                      : AppColors.danger.withValues(alpha: 0.1),
                  child: Text(
                    DateFormat('MMM').format(DateTime(int.parse(d.period.split('-')[0]), int.parse(d.period.split('-')[1]), 1)),
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                ),
                title: Text(d.period, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text('${d.invoiceCount} invoices'),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('৳${d.amount.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.success)),
                    Text('Exp: ৳${d.expected.toStringAsFixed(0)}', style: TextStyle(fontSize: 11, color: AppColors.mutedText)),
                    const SizedBox(height: 2),
                    LinearProgressIndicator(value: rate, backgroundColor: AppColors.border, color: AppColors.success, minHeight: 4),
                  ],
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

/// Outstanding dues aging report.
class _OutstandingDuesReport extends ConsumerWidget {
  const _OutstandingDuesReport();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dataAsync = ref.watch(outstandingDuesAgingProvider);

    return dataAsync.when(
      data: (data) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ...data.map((d) => Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: d.color.withValues(alpha: 0.1),
                child: Text(d.label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: d.color)),
              ),
              title: Text(d.label, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text('${d.count} invoices'),
              trailing: Text('৳${d.amount.toStringAsFixed(0)}', style: TextStyle(fontWeight: FontWeight.w700, color: d.color)),
            ),
          )),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text('Total Outstanding', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Text('৳${data.fold<double>(0, (sum, d) => sum + d.amount).toStringAsFixed(0)}',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.danger,
                          )),
                ],
              ),
            ),
          ),
        ),
      ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }
}

/// Batch income report.
class _BatchIncomeReport extends ConsumerWidget {
  const _BatchIncomeReport({required this.range});

  final ReportDateRange range;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dataAsync = ref.watch(batchIncomeReportProvider(range));

    return dataAsync.when(
      data: (data) {
        if (data.isEmpty) return const Center(child: Text('No data'));
        return ListView.builder(
          itemCount: data.length,
          itemBuilder: (context, i) {
            final d = data[i];
            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                  child: Text('${i + 1}', style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)),
                ),
                title: Text(d.batchName, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text('${d.studentCount} students'),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('৳${d.collected.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.success)),
                    Text('Exp: ৳${d.expected.toStringAsFixed(0)}', style: TextStyle(fontSize: 11, color: AppColors.mutedText)),
                    const SizedBox(height: 2),
                    LinearProgressIndicator(value: d.collectionRate, backgroundColor: AppColors.border, color: AppColors.success, minHeight: 4),
                  ],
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

/// Payment method breakdown.
class _PaymentMethodReport extends ConsumerWidget {
  const _PaymentMethodReport({required this.range});

  final ReportDateRange range;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dataAsync = ref.watch(paymentMethodBreakdownProvider(range));

    return dataAsync.when(
      data: (data) {
        if (data.isEmpty) return const Center(child: Text('No payments in this period'));
        final total = data.fold<double>(0, (sum, d) => sum + d.amount);
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ...data.map((d) => Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                  child: Icon(_methodIcon(d.method), color: AppColors.primary),
                ),
                title: Text(d.method.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text('${d.count} transactions'),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('৳${d.amount.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text('${(d.percentage * 100).toStringAsFixed(1)}%', style: TextStyle(fontSize: 11, color: AppColors.mutedText)),
                  ],
                ),
              ),
            )),
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total', style: TextStyle(fontWeight: FontWeight.w600)),
                    Text('৳${total.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
                  ],
                ),
              ),
            ),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }

  IconData _methodIcon(String method) {
    switch (method) {
      case 'cash': return Icons.money;
      case 'bKash': return Icons.phone_android;
      case 'nagad': return Icons.account_balance_wallet;
      case 'bank': return Icons.account_balance;
      default: return Icons.payment;
    }
  }
}

/// Student statements (placeholder - navigate to student).
class _StudentStatementsReport extends StatelessWidget {
  const _StudentStatementsReport();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.description, size: 64, color: AppColors.mutedText),
          const SizedBox(height: 16),
          Text('Student Statements', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text('Select a student from the Students tab to view their statement',
              style: TextStyle(color: AppColors.mutedText), textAlign: TextAlign.center),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => context.go('/students'),
            child: const Text('Go to Students'),
          ),
        ],
      ),
    );
  }
}

/// Annual summary.
class _AnnualSummaryReport extends ConsumerWidget {
  const _AnnualSummaryReport({required this.year});

  final int year;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dataAsync = ref.watch(annualSummaryProvider(year));

    return dataAsync.when(
      data: (data) => SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Summary cards
            Row(
              children: [
                Expanded(child: _SummaryCard(label: 'Income', value: '৳${data.totalIncome.toStringAsFixed(0)}', color: AppColors.success)),
                const SizedBox(width: 12),
                Expanded(child: _SummaryCard(label: 'Expenses', value: '৳${data.totalExpenses.toStringAsFixed(0)}', color: AppColors.danger)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _SummaryCard(label: 'Profit', value: '৳${data.netProfit.toStringAsFixed(0)}', color: data.netProfit >= 0 ? AppColors.success : AppColors.danger)),
                const SizedBox(width: 12),
                Expanded(child: _SummaryCard(label: 'Margin', value: '${(data.profitMargin * 100).toStringAsFixed(1)}%', color: AppColors.primary)),
              ],
            ),
            const SizedBox(height: 24),
            // Monthly breakdown
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Monthly Breakdown', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 12),
                    ...data.monthlyBreakdown.map((m) => _MonthlyRow(month: m)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(label, style: TextStyle(color: AppColors.mutedText, fontSize: 13)),
            const SizedBox(height: 8),
            Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: color)),
          ],
        ),
      ),
    );
  }
}

class _MonthlyRow extends StatelessWidget {
  const _MonthlyRow({required this.month});

  final MonthlyIncome month;

  @override
  Widget build(BuildContext context) {
    final rate = month.expected > 0 ? month.amount / month.expected : 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox(width: 80, child: Text(month.period, style: const TextStyle(fontWeight: FontWeight.w600))),
          Expanded(child: Text('Collected: ৳${month.amount.toStringAsFixed(0)}')),
          Expanded(child: Text('Expected: ৳${month.expected.toStringAsFixed(0)}')),
          SizedBox(width: 60, child: Text('${(rate * 100).toStringAsFixed(0)}%', style: TextStyle(fontWeight: FontWeight.w700, color: rate >= 1 ? AppColors.success : rate >= 0.8 ? AppColors.warning : AppColors.danger))),
        ],
      ),
    );
  }
}

/// Profit & Loss report.
class _ProfitLossReport extends ConsumerWidget {
  const _ProfitLossReport({required this.range});

  final ReportDateRange range;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profitAsync = ref.watch(profitSummaryProvider(range));
    final expensesAsync = ref.watch(expenseBreakdownProvider(range));

    return Column(
      children: [
        profitAsync.when(
          data: (profit) => Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: _SummaryCard(label: 'Income', value: '৳${profit.totalIncome.toStringAsFixed(0)}', color: AppColors.success)),
                    const SizedBox(width: 12),
                    Expanded(child: _SummaryCard(label: 'Expenses', value: '৳${profit.totalExpenses.toStringAsFixed(0)}', color: AppColors.danger)),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _SummaryCard(label: 'Profit', value: '৳${profit.netProfit.toStringAsFixed(0)}', color: profit.netProfit >= 0 ? AppColors.success : AppColors.danger)),
                    const SizedBox(width: 12),
                    Expanded(child: _SummaryCard(label: 'Margin', value: '${(profit.profitMargin * 100).toStringAsFixed(1)}%', color: AppColors.primary)),
                  ],
                ),
              ],
            ),
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Error: $e')),
        ),
        Expanded(
          child: expensesAsync.when(
            data: (expenses) {
              if (expenses.isEmpty) return const Center(child: Text('No expenses recorded'));
              return ListView.builder(
                itemCount: expenses.length,
                itemBuilder: (context, i) {
                  final e = expenses[i];
                  final pct = profitAsync.value?.totalIncome != null && profitAsync.value!.totalIncome > 0
                      ? e.amount / profitAsync.value!.totalIncome
                      : 0.0;
                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: ListTile(
                      leading: CircleAvatar(backgroundColor: AppColors.danger.withValues(alpha: 0.1), child: Icon(Icons.receipt, color: AppColors.danger)),
                      title: Text(e.category, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('${e.count} transactions'),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('৳${e.amount.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.danger)),
                          Text('${(pct * 100).toStringAsFixed(1)}% of income', style: TextStyle(fontSize: 11, color: AppColors.mutedText)),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Error: $e')),
          ),
        ),
      ],
    );
  }
}
