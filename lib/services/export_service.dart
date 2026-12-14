import 'dart:convert';
import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/bill.dart';
import '../models/shop_settings.dart';

class ExportService {
  static final _df = DateFormat('dd-MM-yyyy HH:mm');

  static String _esc(Object? v) {
    final s = '$v';
    return (s.contains(',') || s.contains('"') || s.contains('\n'))
        ? '"${s.replaceAll('"', '""')}"'
        : s;
  }

  static Uint8List csvBytes(List<Bill> bills) {
    final rows = <List<Object?>>[
      [
        'Invoice', 'Date', 'Customer', 'Phone', 'Weight (kg)', 'Rate', 'Subtotal',
        'Offer', 'Free kg', 'Offer discount', 'Extra discount', 'GST', 'Total',
        'Payment', 'Paid', 'Balance'
      ],
      for (final b in bills)
        [
          b.invoiceNo, _df.format(b.createdAt), b.customerName, b.phone,
          b.totalWeight.toStringAsFixed(3), b.rate, b.subtotal.toStringAsFixed(2),
          b.offerName, b.freeKg, b.offerDiscount.toStringAsFixed(2),
          b.extraDiscount.toStringAsFixed(2), b.gst.toStringAsFixed(2),
          b.total.toStringAsFixed(2), b.paymentMode, b.paid.toStringAsFixed(2),
          b.balance.toStringAsFixed(2),
        ],
    ];
    final text = rows.map((r) => r.map(_esc).join(',')).join('\n');
    return Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode(text)]); // BOM for Excel
  }

  static Future<Uint8List> reportPdf(List<Bill> bills, ShopSettings s, String range) async {
    final doc = pw.Document();
    final sales = bills.fold<double>(0, (a, b) => a + b.total);
    final kg = bills.fold<double>(0, (a, b) => a + b.totalWeight);
    final disc = bills.fold<double>(0, (a, b) => a + b.totalDiscount);
    final due = bills.fold<double>(0, (a, b) => a + b.balance);
    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      margin: const pw.EdgeInsets.all(28),
      build: (_) => [
        pw.Text('${s.shopName} - Sales Report',
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
        pw.Text(range, style: const pw.TextStyle(fontSize: 10)),
        pw.SizedBox(height: 6),
        pw.Text(
            'Bills: ${bills.length}   Weight: ${kg.toStringAsFixed(2)} kg   '
            'Sales: Rs.${sales.toStringAsFixed(2)}   Discounts: Rs.${disc.toStringAsFixed(2)}   '
            'Due: Rs.${due.toStringAsFixed(2)}',
            style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 10),
        pw.TableHelper.fromTextArray(
          headers: ['Invoice', 'Date', 'Customer', 'Phone', 'Kg', 'Offer', 'Total', 'Payment', 'Balance'],
          data: [
            for (final b in bills)
              [
                b.invoiceNo, _df.format(b.createdAt), b.customerName, b.phone,
                b.totalWeight.toStringAsFixed(2), b.offerName,
                b.total.toStringAsFixed(2), b.paymentMode, b.balance.toStringAsFixed(2),
              ]
          ],
          headerStyle: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
          cellStyle: const pw.TextStyle(fontSize: 8),
        ),
      ],
    ));
    return doc.save();
  }
}
