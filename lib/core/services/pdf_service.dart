import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:splitz/app/utils/currency_formatter.dart';
import 'package:splitz/features/split_bill/domain/entities/split_entities.dart';

class PdfService {
  static Future<Uint8List> generateSplitBillPdf(List<SplitResultLine> results, String title) async {
    final pdf = pw.Document();

    final grandTotal = results.fold<int>(0, (sum, line) => sum + line.grandTotal);
    final totalTax = results.fold<int>(0, (sum, line) => sum + line.taxShare);
    final totalService = results.fold<int>(0, (sum, line) => sum + line.serviceShare);
    final totalDiscount = results.fold<int>(0, (sum, line) => sum + line.discountShare);
    final subtotal = results.fold<int>(0, (sum, line) => sum + line.itemSubtotal);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            _buildHeader(title),
            pw.SizedBox(height: 20),
            _buildParticipantsList(results),
            pw.Divider(),
            _buildTotalSummary(subtotal, totalTax, totalService, totalDiscount, grandTotal),
            pw.SizedBox(height: 40),
            pw.Center(
              child: pw.Text(
                'Terima kasih telah menggunakan Splitz!',
                style: const pw.TextStyle(color: PdfColors.grey, fontSize: 12),
              ),
            ),
          ];
        },
      ),
    );

    return pdf.save();
  }

  static pw.Widget _buildHeader(String title) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          title.toUpperCase(),
          style: pw.TextStyle(
            fontSize: 24,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.blue800,
          ),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          'Ringkasan Pengeluaran Anda',
          style: const pw.TextStyle(fontSize: 14, color: PdfColors.grey700),
        ),
        pw.SizedBox(height: 16),
        pw.Text(
          'Tanggal: ${DateTime.now().toLocal().toString().split(' ')[0]}',
          style: const pw.TextStyle(fontSize: 12),
        ),
      ],
    );
  }

  static pw.Widget _buildParticipantsList(List<SplitResultLine> results) {
    return pw.Column(
      children: results.map((line) {
        return pw.Container(
          margin: const pw.EdgeInsets.only(bottom: 12),
          padding: const pw.EdgeInsets.all(12),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.grey300),
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    line.participantName,
                    style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.Text(
                    rupiahFormatter.format(line.grandTotal),
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.blue800,
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 8),
              pw.Text(
                'Subtotal: ${rupiahFormatter.format(line.itemSubtotal)}',
                style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey800),
              ),
              pw.Row(
                children: [
                  pw.Text(
                    'Pajak: ${rupiahFormatter.format(line.taxShare)} | ',
                    style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
                  ),
                  pw.Text(
                    'Service: ${rupiahFormatter.format(line.serviceShare)} | ',
                    style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
                  ),
                  pw.Text(
                    'Diskon: ${rupiahFormatter.format(line.discountShare)}',
                    style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
                  ),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  static pw.Widget _buildTotalSummary(
    int subtotal,
    int tax,
    int service,
    int discount,
    int grandTotal,
  ) {
    return pw.Container(
      alignment: pw.Alignment.centerRight,
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          _buildSummaryRow('Total Subtotal:', subtotal),
          _buildSummaryRow('Total Pajak:', tax),
          _buildSummaryRow('Total Service:', service),
          _buildSummaryRow('Total Diskon:', discount, isDiscount: true),
          pw.SizedBox(height: 8),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: pw.BoxDecoration(
              color: PdfColors.blue50,
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
            ),
            child: pw.Row(
              mainAxisSize: pw.MainAxisSize.min,
              children: [
                pw.Text(
                  'GRAND TOTAL:',
                  style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
                ),
                pw.SizedBox(width: 16),
                pw.Text(
                  rupiahFormatter.format(grandTotal),
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.blue800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildSummaryRow(String label, int value, {bool isDiscount = false}) {
    if (value == 0) return pw.SizedBox();
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisSize: pw.MainAxisSize.min,
        children: [
          pw.Text(label, style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey700)),
          pw.SizedBox(width: 16),
          pw.Text(
            isDiscount ? '-${rupiahFormatter.format(value)}' : rupiahFormatter.format(value),
            style: pw.TextStyle(
              fontSize: 12,
              color: isDiscount ? PdfColors.red : PdfColors.black,
            ),
          ),
        ],
      ),
    );
  }
}
