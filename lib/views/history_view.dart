import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../controllers/history_controller.dart';
import '../controllers/settings_controller.dart';
import '../services/export_service.dart';
import '../utils/format.dart';
import 'invoice_dialog.dart';

class HistoryView extends StatefulWidget {
  const HistoryView({super.key});
  @override
  State<HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends State<HistoryView> {
  final _phone = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final h = context.read<HistoryController>();
      _phone.text = h.phone;
      h.load();
    });
  }

  Future<void> _pickRange(HistoryController h) async {
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      initialDateRange: DateTimeRange(
          start: h.from, end: h.to.subtract(const Duration(days: 1))),
    );
    if (r != null) h.custom(r.start, r.end);
  }

  Future<void> _export(HistoryController h, bool pdf) async {
    final bills = h.bills;
    final messenger = ScaffoldMessenger.of(context);
    if (bills.isEmpty) {
      messenger.showSnackBar(const SnackBar(content: Text('Nothing to download for these filters')));
      return;
    }
    final settings = context.read<SettingsController>().settings;
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    if (pdf) {
      final bytes = await ExportService.reportPdf(bills, settings, h.rangeLabel);
      await FileSaver.instance.saveFile(
          name: 'sales_report_$stamp', bytes: bytes, ext: 'pdf', mimeType: MimeType.pdf);
    } else {
      await FileSaver.instance.saveFile(
          name: 'sales_$stamp',
          bytes: ExportService.csvBytes(bills),
          ext: 'csv',
          mimeType: MimeType.csv);
    }
    messenger.showSnackBar(SnackBar(content: Text('Downloaded ${bills.length} bills')));
  }

  Widget _stat(String label, String value, IconData icon) => SizedBox(
        width: 170,
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              Icon(icon),
              const SizedBox(width: 10),
              Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: Theme.of(context).textTheme.bodySmall),
                Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
              ])),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final h = context.watch<HistoryController>();
    final bills = h.bills;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 950),
        child: ListView(padding: const EdgeInsets.all(12), children: [
          Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
            ChoiceChip(label: const Text('Today'), selected: h.preset == 'today', onSelected: (_) => h.today()),
            ChoiceChip(label: const Text('7 days'), selected: h.preset == '7days', onSelected: (_) => h.last7()),
            ChoiceChip(label: const Text('This month'), selected: h.preset == 'month', onSelected: (_) => h.thisMonth()),
            ActionChip(
                avatar: const Icon(Icons.date_range, size: 18),
                label: Text(h.preset == 'custom' ? h.rangeLabel : 'Custom range'),
                onPressed: () => _pickRange(h)),
          ]),
          const SizedBox(height: 12),
          Wrap(spacing: 12, runSpacing: 12, crossAxisAlignment: WrapCrossAlignment.center, children: [
            SizedBox(
                width: 200,
                child: TextField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: 'Customer phone',
                    isDense: true,
                    suffixIcon: IconButton(
                        icon: const Icon(Icons.search),
                        onPressed: () => h.setPhone(normalizePhone(_phone.text))),
                  ),
                  onSubmitted: (v) => h.setPhone(normalizePhone(v)),
                )),
            if (h.phone.isNotEmpty)
              TextButton(
                  onPressed: () {
                    _phone.clear();
                    h.setPhone('');
                  },
                  child: const Text('Clear')),
            SizedBox(
              width: 140,
              child: DropdownButtonFormField<String>(
                value: h.payment,
                decoration: const InputDecoration(labelText: 'Payment', isDense: true),
                items: [for (final p in ['All', 'Cash', 'UPI', 'Card']) DropdownMenuItem(value: p, child: Text(p))],
                onChanged: (v) => h.setPayment(v ?? 'All'),
              ),
            ),
            SizedBox(
              width: 150,
              child: DropdownButtonFormField<String>(
                value: h.offerFilter,
                decoration: const InputDecoration(labelText: 'Offer', isDense: true),
                items: [for (final p in ['All', 'With offer', 'No offer']) DropdownMenuItem(value: p, child: Text(p))],
                onChanged: (v) => h.setOfferFilter(v ?? 'All'),
              ),
            ),
            IconButton(onPressed: h.load, icon: const Icon(Icons.refresh), tooltip: 'Refresh'),
            PopupMenuButton<String>(
              tooltip: 'Download filtered bills',
              onSelected: (v) => _export(h, v == 'pdf'),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'csv', child: Text('Download CSV (Excel)')),
                PopupMenuItem(value: 'pdf', child: Text('Download PDF report')),
              ],
              child: const Chip(avatar: Icon(Icons.download, size: 18), label: Text('Download')),
            ),
          ]),
          const SizedBox(height: 8),
          Wrap(spacing: 4, runSpacing: 4, children: [
            _stat('Bills', '${bills.length}', Icons.receipt),
            _stat('Weight', kgText(h.totalWeight), Icons.scale),
            _stat('Sales', rs(h.totalSales), Icons.payments),
            _stat('Discounts', rs(h.totalDiscount), Icons.local_offer),
            _stat('Due', rs(h.totalDue), Icons.account_balance_wallet),
          ]),
          const SizedBox(height: 8),
          if (h.loading)
            const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
          else if (h.error != null)
            Card(
                color: Theme.of(context).colorScheme.errorContainer,
                child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: SelectableText(
                        'Error: ${h.error}\n\nIf this mentions an index, open the link in the message once to create it.')))
          else if (bills.isEmpty)
            const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('No bills for these filters')))
          else
            for (final b in bills)
              Card(
                child: ListTile(
                  onTap: () => showInvoiceDialog(context, b),
                  title: Text('${b.invoiceNo}  •  ${b.customerName}'),
                  subtitle: Text('${dateTimeFmt.format(b.createdAt)}  •  ${kgText(b.totalWeight)}  •  ${b.paymentMode}'
                      '${b.offerName.isNotEmpty ? '  •  ${b.offerName}' : ''}'),
                  trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text(rs(b.total), style: const TextStyle(fontWeight: FontWeight.bold)),
                    if (b.balance > 0)
                      Text('Due ${rs(b.balance)}', style: TextStyle(color: Colors.red.shade700, fontSize: 12)),
                  ]),
                ),
              ),
        ]),
      ),
    );
  }
}
