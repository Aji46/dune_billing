import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/bill.dart';
import '../models/shop_settings.dart';

class InvoiceService {
  // The default PDF font has no ₹ glyph, so the PDF uses "Rs."
  static String _m(num v) => 'Rs.${v.toStringAsFixed(2)}';
  static final _df = DateFormat('dd MMM yyyy, hh:mm a');

  static Future<Uint8List> invoicePdf(Bill b, ShopSettings s) async {
    final doc = pw.Document();
    final logoBytes = (await rootBundle.load('assets/dune_women_logo.png'))
        .buffer
        .asUint8List();
    final logo = pw.MemoryImage(logoBytes);
    pw.Widget line(String l, String v, {bool bold = false, double size = 10}) =>
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
          child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(l,
                    style: pw.TextStyle(
                        fontSize: size,
                        fontWeight: bold ? pw.FontWeight.bold : null)),
                pw.Text(v,
                    style: pw.TextStyle(
                        fontSize: size,
                        fontWeight: bold ? pw.FontWeight.bold : null)),
              ]),
        );

    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a5,
      margin: const pw.EdgeInsets.all(24),
      build: (_) => [
        pw.Center(
            child:
                pw.Image(logo, width: 210, height: 60, fit: pw.BoxFit.contain)),
        pw.Center(
            child: pw.Text(s.shopName,
                style: pw.TextStyle(
                    fontSize: 15, fontWeight: pw.FontWeight.bold))),
        if (s.address.isNotEmpty)
          pw.Center(
              child:
                  pw.Text(s.address, style: const pw.TextStyle(fontSize: 9))),
        pw.Center(
            child: pw.Text(
                'Phone: ${s.phone}   WhatsApp: +${s.countryCode} ${s.whatsapp}',
                style: const pw.TextStyle(fontSize: 9))),
        if (s.gstin.isNotEmpty)
          pw.Center(
              child: pw.Text('GSTIN: ${s.gstin}',
                  style: const pw.TextStyle(fontSize: 9))),
        pw.Divider(),
        pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
          pw.Text('Invoice: ${b.invoiceNo}',
              style:
                  pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
          pw.Text(_df.format(b.createdAt),
              style: const pw.TextStyle(fontSize: 10)),
        ]),
        pw.Text(
            'Customer: ${b.customerName}${b.phone.isEmpty ? '' : '  (${b.phone})'}',
            style: const pw.TextStyle(fontSize: 10)),
        pw.SizedBox(height: 8),
        pw.TableHelper.fromTextArray(
          headers: ['#', 'Item', 'Weight', 'Rate/kg', 'Amount'],
          data: [
            for (var i = 0; i < b.items.length; i++)
              [
                '${i + 1}',
                b.items[i].name,
                '${b.items[i].weightKg.toStringAsFixed(3)} kg',
                _m(b.rate),
                _m(b.items[i].amount),
              ]
          ],
          headerStyle:
              pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
          cellStyle: const pw.TextStyle(fontSize: 8),
          cellAlignments: {
            0: pw.Alignment.center,
            1: pw.Alignment.centerLeft,
            2: pw.Alignment.centerRight,
            3: pw.Alignment.centerRight,
            4: pw.Alignment.centerRight,
          },
        ),
        pw.SizedBox(height: 8),
        line('Total weight', '${b.totalWeight.toStringAsFixed(3)} kg'),
        line('Rate', '${_m(b.rate)} / kg'),
        line('Subtotal', _m(b.subtotal)),
        if (b.offerDiscount > 0)
          line('Offer: ${b.offerName}', '- ${_m(b.offerDiscount)}'),
        if (b.offerDetails.isNotEmpty)
          pw.Text(
            'Offer details: ${b.offerDetails.replaceAll('₹', 'Rs.')}',
            style: const pw.TextStyle(fontSize: 9),
          ),
        if (b.freeKg > 0)
          line('Free weight', '${b.freeKg.toStringAsFixed(3)} kg'),
        if (b.extraDiscount > 0)
          line('Extra discount', '- ${_m(b.extraDiscount)}'),
        if (b.gst > 0) line('GST (${b.gstPercent}%)', _m(b.gst)),
        if (b.roundOff.abs() > 0.001) line('Round off', _m(b.roundOff)),
        pw.Divider(),
        line('TOTAL', _m(b.total), bold: true, size: 14),
        line('Paid (${b.paymentMode})', _m(b.paid)),
        if (b.balance > 0) line('Balance due', _m(b.balance), bold: true),
        pw.SizedBox(height: 14),
        pw.Center(
            child: pw.Text(s.footer, style: const pw.TextStyle(fontSize: 10))),
      ],
    ));
    return doc.save();
  }
}
