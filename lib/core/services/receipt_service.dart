import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../features/pos/models/transaction.dart';

final receiptServiceProvider = Provider<ReceiptService>((ref) {
  return ReceiptService();
});

class ReceiptService {
  /// Generates a PDF receipt for the given transaction and opens the native
  /// share sheet so the user can share it via WhatsApp, email, etc.
  Future<void> shareReceipt(
    Transaction transaction, {
    String businessName = 'EasySell POS',
  }) async {
    try {
      final pdfBytes = await _buildPdf(transaction, businessName);
  final PdfDocument document = PdfDocument();

      // Save to temp file
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/receipt_${transaction.id}.pdf');
      await file.writeAsBytes(pdfBytes);

      // Share
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'application/pdf')],
          subject: 'Receipt – ${transaction.id}',
          text: 'Please find your receipt attached.',
        ),
        // [XFile(file.path, mimeType: 'application/pdf')],
        // subject: 'Receipt – ${transaction.id}',
        // text: 'Please find your receipt attached.',
      );
    } catch (e) {
      debugPrint('Could not share receipt: $e');
    }
  }

  /// Previews/Prints the PDF inside the app using the Printing package.
  Future<void> printReceipt(
    Transaction transaction, {
    String businessName = 'EasySell POS',
  }) async {
    await Printing.layoutPdf(
      onLayout: (_) async => await _buildPdf(transaction, businessName),
    );
  }

  // ---------------------------------------------------------------------------
  // PDF builder
  // ---------------------------------------------------------------------------

  Future<Uint8List> _buildPdf(
    Transaction transaction,
    String businessName,
  ) async {
    final doc = pw.Document();

    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final dt = transaction.createdAt;
    final hours = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    final dateStr =
        '${dt.day} ${months[dt.month - 1]} ${dt.year}  $hours:${dt.minute.toString().padLeft(2, '0')} $period';

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80,
        margin: const pw.EdgeInsets.all(16),
        build: (ctx) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              // --- Header ---
              pw.Center(
                child: pw.Text(
                  businessName,
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Center(
                child: pw.Text(
                  'RECEIPT',
                  style: pw.TextStyle(fontSize: 12, letterSpacing: 3),
                ),
              ),
              pw.Divider(),

              // --- Meta ---
              _row('Date', dateStr),
              _row('Transaction', '#${transaction.id}'),
              _row('Payment', transaction.paymentMethod),
              _row('Status', transaction.status),
              pw.Divider(),

              // --- Items header ---
              pw.Row(
                children: [
                  pw.Expanded(
                    flex: 4,
                    child: pw.Text(
                      'ITEM',
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                  ),
                  pw.Expanded(
                    child: pw.Text(
                      'QTY',
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      'PRICE',
                      textAlign: pw.TextAlign.right,
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      'TOTAL',
                      textAlign: pw.TextAlign.right,
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                  ),
                ],
              ),
              pw.Divider(borderStyle: pw.BorderStyle.dashed),

              // --- Items ---
              ...transaction.items.map(
                (item) => pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(vertical: 2),
                  child: pw.Row(
                    children: [
                      pw.Expanded(
                        flex: 4,
                        child: pw.Text(
                          item.name,
                          style: const pw.TextStyle(fontSize: 10),
                        ),
                      ),
                      pw.Expanded(
                        child: pw.Text(
                          '${item.quantity}',
                          textAlign: pw.TextAlign.center,
                          style: const pw.TextStyle(fontSize: 10),
                        ),
                      ),
                      pw.Expanded(
                        flex: 2,
                        child: pw.Text(
                          '${item.price.toStringAsFixed(0)}',
                          textAlign: pw.TextAlign.right,
                          style: const pw.TextStyle(fontSize: 10),
                        ),
                      ),
                      pw.Expanded(
                        flex: 2,
                        child: pw.Text(
                          '${item.subtotal.toStringAsFixed(0)}',
                          textAlign: pw.TextAlign.right,
                          style: const pw.TextStyle(fontSize: 10),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              pw.Divider(borderStyle: pw.BorderStyle.dashed),

              // --- Totals ---
              _row(
                'Subtotal',
                'PKR ${transaction.subtotal.toStringAsFixed(0)}',
              ),
              if (transaction.tax > 0)
                _row('Tax', 'PKR ${transaction.tax.toStringAsFixed(0)}'),
              if (transaction.discount > 0)
                _row(
                  'Discount',
                  '-PKR ${transaction.discount.toStringAsFixed(0)}',
                ),
              pw.Divider(),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'TOTAL',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  pw.Text(
                    'PKR ${transaction.total.toStringAsFixed(0)}',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
              pw.Divider(),
              pw.SizedBox(height: 8),

              // --- Footer ---
              pw.Center(
                child: pw.Text(
                  'Thank you for your purchase!',
                  style: const pw.TextStyle(fontSize: 10),
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Center(
                child: pw.Text(
                  'Powered by EasySell POS',
                  style: const pw.TextStyle(fontSize: 8),
                ),
              ),
            ],
          );
        },
      ),
    );

    return Uint8List.fromList(await doc.save());
  }

  pw.Widget _row(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: const pw.TextStyle(fontSize: 10)),
          pw.Text(value, style: const pw.TextStyle(fontSize: 10)),
        ],
      ),
    );
  }
}
