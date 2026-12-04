import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../domain/fee_entities.dart';

/// Service for generating PDF receipts.
class ReceiptService {
  ReceiptService();

  /// Generate a PDF receipt for a payment.
  Future<Uint8List> generateReceipt({
    required Payment payment,
    required String studentName,
    required String teacherName,
    String? instituteName,
    String? logoPath,
    String? currency,
  }) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Header
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        instituteName ?? teacherName,
                        style: pw.TextStyle(
                          fontSize: 20,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        teacherName,
                        style: const pw.TextStyle(
                          fontSize: 12,
                          color: PdfColors.grey700,
                        ),
                      ),
                    ],
                  ),
                  if (logoPath != null && File(logoPath).existsSync())
                    pw.Container(
                      width: 60,
                      height: 60,
                      child: pw.Image(
                        pw.MemoryImage(File(logoPath).readAsBytesSync()),
                        fit: pw.BoxFit.contain,
                      ),
                    ),
                ],
              ),

              pw.SizedBox(height: 30),

              // Receipt title
              pw.Text(
                'PAYMENT RECEIPT',
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.indigo,
                ),
              ),

              pw.SizedBox(height: 20),

              // Receipt number and date
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Receipt No: ${payment.receiptNo ?? 'N/A'}',
                    style: const pw.TextStyle(fontSize: 11),
                  ),
                  pw.Text(
                    'Date: ${_formatDate(payment.paidOn)}',
                    style: const pw.TextStyle(fontSize: 11),
                  ),
                ],
              ),

              pw.Divider(),

              pw.SizedBox(height: 12),

              // Student info
              pw.Text(
                'Student: $studentName',
                style: const pw.TextStyle(fontSize: 13),
              ),

              pw.SizedBox(height: 8),

              // Payment details
              pw.Text(
                'Amount: ${currency ?? 'BDT'} ${payment.amount.toStringAsFixed(2)}',
                style: pw.TextStyle(
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),

              pw.SizedBox(height: 8),

              pw.Text(
                'Method: ${_methodLabel(payment.method)}',
                style: const pw.TextStyle(fontSize: 12),
              ),

              if (payment.referenceNo != null) ...[
                pw.SizedBox(height: 4),
                pw.Text(
                  'Reference: ${payment.referenceNo}',
                  style: const pw.TextStyle(fontSize: 11),
                ),
              ],

              if (payment.note != null) ...[
                pw.SizedBox(height: 8),
                pw.Text(
                  'Note: ${payment.note}',
                  style: const pw.TextStyle(fontSize: 11),
                ),
              ],

              pw.Spacer(),

              // Footer
              pw.Divider(),

              pw.SizedBox(height: 12),

              pw.Text(
                'Thank you for your payment!',
                style: pw.TextStyle(
                  fontSize: 11,
                  color: PdfColors.grey700,
                ),
              ),

              pw.SizedBox(height: 4),

              pw.Text(
                'This is a computer-generated receipt.',
                style: pw.TextStyle(
                  fontSize: 9,
                  color: PdfColors.grey500,
                ),
              ),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  /// Print a receipt.
  Future<void> printReceipt(Uint8List pdfData) async {
    await Printing.layoutPdf(onLayout: (format) async => pdfData);
  }

  /// Share a receipt via any app.
  Future<void> shareReceipt({
    required Uint8List pdfData,
    required String receiptNo,
  }) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/receipt_$receiptNo.pdf');
    await file.writeAsBytes(pdfData);

    await Share.shareXFiles(
      [XFile(file.path)],
      subject: 'Payment Receipt - $receiptNo',
      text: 'Payment receipt from Tuition Mate',
    );
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${date.day.toString().padLeft(2, '0')} ${months[date.month - 1]} ${date.year}';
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
        return 'Bank Transfer';
      case PaymentMethod.other:
        return 'Other';
    }
  }
}
