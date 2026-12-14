import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../controllers/settings_controller.dart';
import '../models/bill.dart';
import '../services/invoice_service.dart';
import '../services/whatsapp_invoice_share_service.dart';
import '../utils/format.dart';

Future<void> showInvoiceDialog(BuildContext context, Bill bill) =>
    showDialog(context: context, builder: (_) => InvoiceDialog(bill: bill));

class InvoiceDialog extends StatelessWidget {
  final Bill bill;
  const InvoiceDialog({super.key, required this.bill});

  void _snack(BuildContext c, String m) =>
      ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

  @override
  Widget build(BuildContext context) {
    final s = context.read<SettingsController>().settings;
    final b = bill;

    Widget line(String l, String v, {bool bold = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child:
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(l,
                style: TextStyle(fontWeight: bold ? FontWeight.bold : null)),
            Text(v,
                style: TextStyle(fontWeight: bold ? FontWeight.bold : null)),
          ]),
        );

    Future<void> shareInvoicePdf() async {
      final phone = b.phone.replaceAll(RegExp(r'\D'), '');
      final countryCode = s.countryCode.replaceAll(RegExp(r'\D'), '');
      final destination = '+$countryCode$phone';
      if (phone.isEmpty || countryCode.isEmpty) {
        _snack(context,
            'Add a valid customer phone number and country code first.');
        return;
      }

      if (kIsWeb) {
        try {
          final opened = await WhatsAppInvoiceShareService.openWhatsAppWebChat(
            phone: '$countryCode$phone',
          );
          if (!opened) {
            throw StateError('Could not open WhatsApp Web.');
          }
          final bytes = await InvoiceService.invoicePdf(b, s);
          await FileSaver.instance.saveFile(
            name: b.invoiceNo,
            bytes: bytes,
            ext: 'pdf',
            mimeType: MimeType.pdf,
          );
          if (context.mounted) {
            _snack(
              context,
              'WhatsApp Web opened for $destination. Attach ${b.invoiceNo}.pdf in that chat, then tap Send.',
            );
          }
        } catch (e) {
          if (context.mounted) {
            _snack(context, 'Could not open WhatsApp Web or save the PDF: $e');
          }
        }
        return;
      }

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Send invoice PDF'),
          content: Text(
            'The invoice PDF will open in WhatsApp. Choose the customer with '
            'this number ($destination), then tap Send.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Open WhatsApp'),
            ),
          ],
        ),
      );
      if (confirmed != true || !context.mounted) return;

      try {
        final bytes = await InvoiceService.invoicePdf(b, s);
        await WhatsAppInvoiceShareService.send(
          pdf: bytes,
          filename: '${b.invoiceNo}.pdf',
        );
      } catch (e) {
        if (context.mounted) _snack(context, 'Could not share PDF invoice: $e');
      }
    }

    Future<void> shareInvoiceImage() async {
      if (kIsWeb) {
        final phone = b.phone.replaceAll(RegExp(r'\D'), '');
        final countryCode = s.countryCode.replaceAll(RegExp(r'\D'), '');
        if (phone.isEmpty || countryCode.isEmpty) {
          _snack(context,
              'Add a valid customer phone number and country code first.');
          return;
        }

        try {
          final opened = await WhatsAppInvoiceShareService.openWhatsAppWebChat(
            phone: '$countryCode$phone',
          );
          if (!opened) {
            throw StateError('Could not open WhatsApp Web.');
          }
          final pdf = await InvoiceService.invoicePdf(b, s);
          final page = await Printing.raster(pdf, pages: [0], dpi: 150).first;
          final png = await page.toPng();
          await FileSaver.instance.saveFile(
            name: b.invoiceNo,
            bytes: png,
            ext: 'png',
            mimeType: MimeType.png,
          );
          if (context.mounted) {
            _snack(
              context,
              'WhatsApp Web opened for +$countryCode$phone. Attach ${b.invoiceNo}.png in that chat, then tap Send.',
            );
          }
        } catch (e) {
          if (context.mounted) {
            _snack(
                context, 'Could not open WhatsApp Web or save the image: $e');
          }
        }
        return;
      }

      try {
        final pdf = await InvoiceService.invoicePdf(b, s);
        final page = await Printing.raster(pdf, pages: [0], dpi: 150).first;
        final png = await page.toPng();
        await SharePlus.instance.share(
          ShareParams(
            files: [
              XFile.fromData(png, mimeType: 'image/png'),
            ],
            fileNameOverrides: ['${b.invoiceNo}.png'],
            title: '${b.invoiceNo}.png',
          ),
        );
      } catch (e) {
        if (context.mounted) {
          _snack(context, 'Could not share invoice image: $e');
        }
      }
    }

    return AlertDialog(
      title: Text('Invoice ${b.invoiceNo}'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    '${b.customerName}${b.phone.isEmpty ? '' : '  •  ${b.phone}'}'),
                Text(dateTimeFmt.format(b.createdAt),
                    style: Theme.of(context).textTheme.bodySmall),
                const Divider(),
                for (final i in b.items)
                  line(
                    '${i.name}  (${i.weightKg.toStringAsFixed(3)} kg × ${rs(b.rate)}/kg)',
                    rs(i.amount),
                  ),
                const Divider(),
                line('Weight', kgText(b.totalWeight)),
                line('Rate', '${rs(b.rate)} / kg'),
                line('Subtotal', rs(b.subtotal)),
                if (b.offerDiscount > 0)
                  line('Offer: ${b.offerName}', '- ${rs(b.offerDiscount)}'),
                if (b.offerDetails.isNotEmpty)
                  Text('Offer details: ${b.offerDetails}'),
                if (b.freeKg > 0) line('Free weight', kgText(b.freeKg)),
                if (b.extraDiscount > 0)
                  line('Discount', '- ${rs(b.extraDiscount)}'),
                if (b.gst > 0) line('GST', rs(b.gst)),
                line('TOTAL', rs(b.total), bold: true),
                line('Paid (${b.paymentMode})', rs(b.paid)),
                if (b.balance > 0)
                  line('Balance due', rs(b.balance), bold: true),
                const SizedBox(height: 16),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  FilledButton.icon(
                    onPressed: b.phone.isEmpty ? null : shareInvoicePdf,
                    icon: const Icon(Icons.picture_as_pdf),
                    label: Text(
                      kIsWeb
                          ? 'Open WhatsApp Web & download PDF'
                          : 'Send invoice to customer',
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: shareInvoiceImage,
                    icon: const Icon(Icons.image_outlined),
                    label: Text(
                      kIsWeb
                          ? 'Open WhatsApp Web & download image'
                          : 'Share invoice as image',
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async => Printing.layoutPdf(
                        name: b.invoiceNo,
                        onLayout: (_) => InvoiceService.invoicePdf(b, s)),
                    icon: const Icon(Icons.print),
                    label: const Text('Print'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final bytes = await InvoiceService.invoicePdf(b, s);
                      await FileSaver.instance.saveFile(
                          name: b.invoiceNo,
                          bytes: bytes,
                          ext: 'pdf',
                          mimeType: MimeType.pdf);
                      if (context.mounted) _snack(context, 'PDF saved');
                    },
                    icon: const Icon(Icons.download),
                    label: const Text('Download PDF'),
                  ),
                ]),
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    b.phone.isEmpty
                        ? 'Add the customer phone number to send an invoice.'
                        : kIsWeb
                            ? 'WhatsApp Web opens the chat for ${b.customerName} (${s.countryCode} ${b.phone}). Attach the downloaded PDF in the chat and tap Send.'
                            : 'WhatsApp opens with the PDF attached. Choose ${b.customerName} (${s.countryCode} ${b.phone}) and tap Send.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ]),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context), child: const Text('Close'))
      ],
    );
  }
}
