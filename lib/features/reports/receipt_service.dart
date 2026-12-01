import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/utils/currency_formatter.dart';
import '../pos/domain/entities/cart_item.dart';

class ReceiptService {
  static Future<File> generate58mmPdf({
    required String shopName,
    required String saleId,
    required List<CartItem> items,
    required int total,
    required int amountReceived,
    required int changeGiven,
  }) async {
    final pdf = pw.Document();
    const pageFormat = PdfPageFormat(
        58 * PdfPageFormat.mm, double.infinity,
        marginAll: 4 * PdfPageFormat.mm);

    pdf.addPage(
      pw.Page(
        pageFormat: pageFormat,
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Center(
                child: pw.Text(shopName,
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12))),
            pw.Center(child: pw.Text('Reçu #$saleId', style: const pw.TextStyle(fontSize: 8))),
            pw.Divider(),
            ...items.map((i) => pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Expanded(
                        child: pw.Text('${i.qty}x ${i.product.name}',
                            style: const pw.TextStyle(fontSize: 8))),
                    pw.Text(formatFcfa(i.total), style: const pw.TextStyle(fontSize: 8)),
                  ],
                )),
            pw.Divider(),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('TOTAL',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
                pw.Text(formatFcfa(total),
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
              ],
            ),
            pw.Text('Reçu: ${formatFcfa(amountReceived)}',
                style: const pw.TextStyle(fontSize: 8)),
            pw.Text('Monnaie: ${formatFcfa(changeGiven)}',
                style: const pw.TextStyle(fontSize: 8)),
            pw.SizedBox(height: 8),
            pw.Center(
                child: pw.Text('Merci de votre visite !',
                    style: const pw.TextStyle(fontSize: 8))),
          ],
        ),
      ),
    );

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/recu_$saleId.pdf');
    await file.writeAsBytes(await pdf.save());
    return file;
  }

  static Future<void> shareOnWhatsApp(File pdfFile) async {
    await Share.shareXFiles([XFile(pdfFile.path)], text: 'Voici votre reçu.');
  }

  static Future<void> printReceipt(File pdfFile) async {
    final bytes = await pdfFile.readAsBytes();
    await Printing.layoutPdf(onLayout: (_) async => bytes);
  }
}
