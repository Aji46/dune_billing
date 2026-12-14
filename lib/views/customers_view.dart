import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import '../controllers/customer_controller.dart';
import '../controllers/settings_controller.dart';
import '../models/bill.dart';
import '../models/customer.dart';
import '../services/firestore_service.dart';
import '../services/invoice_service.dart';
import '../utils/format.dart';
import 'invoice_dialog.dart';

class CustomersView extends StatefulWidget {
  const CustomersView({super.key});
  @override
  State<CustomersView> createState() => _CustomersViewState();
}

class _CustomersViewState extends State<CustomersView> {
  final _q = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
        (_) => context.read<CustomerController>().search('', immediate: true));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<CustomerController>();
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 800),
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _q,
              onChanged: c.search,
              decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  labelText: 'Search by phone number or name'),
            ),
          ),
          if (c.loading) const LinearProgressIndicator(),
          if (c.error != null)
            Padding(padding: const EdgeInsets.all(12), child: Text(c.error!)),
          Expanded(
            child: c.results.isEmpty && !c.loading
                ? const Center(child: Text('No customers found'))
                : ListView.builder(
                    itemCount: c.results.length,
                    itemBuilder: (_, i) {
                      final cu = c.results[i];
                      return Card(
                        margin: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 4),
                        child: ListTile(
                          leading: CircleAvatar(
                              child: Text(cu.name.isEmpty
                                  ? '#'
                                  : cu.name[0].toUpperCase())),
                          title: Text(cu.name.isEmpty ? cu.phone : cu.name),
                          subtitle: Text(
                              '${cu.phone}  •  ${cu.visits} visits  •  ${rs(cu.totalSpent)}'),
                          trailing: cu.due > 0
                              ? Chip(label: Text('Due ${rs(cu.due)}'))
                              : const Icon(Icons.chevron_right),
                          onTap: () => showDialog(
                              context: context,
                              builder: (_) => _CustomerDialog(customer: cu)),
                        ),
                      );
                    },
                  ),
          ),
        ]),
      ),
    );
  }
}

class _CustomerDialog extends StatefulWidget {
  final Customer customer;
  const _CustomerDialog({required this.customer});
  @override
  State<_CustomerDialog> createState() => _CustomerDialogState();
}

class _CustomerDialogState extends State<_CustomerDialog> {
  late Future<List<Bill>> _bills;
  late double _due = widget.customer.due;

  @override
  void initState() {
    super.initState();
    _bills = context.read<FirestoreService>().fetchBills(
        from: DateTime(2020),
        to: DateTime.now().add(const Duration(days: 1)),
        phone: widget.customer.phone,
        limit: 30);
  }

  Future<void> _receive() async {
    final t = TextEditingController();
    final amt = await showDialog<double>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Receive payment'),
        content: TextField(
            controller: t,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
                prefixText: '₹ ', helperText: 'Due: ${rs(_due)}')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, double.tryParse(t.text)),
              child: const Text('Save')),
        ],
      ),
    );
    if (amt == null || amt <= 0 || !mounted) return;
    final paid = amt > _due ? _due : amt;
    await context
        .read<CustomerController>()
        .receivePayment(widget.customer, paid);
    if (mounted) setState(() => _due -= paid);
  }

  Future<void> _shareInvoice(Bill bill) async {
    try {
      final settings = context.read<SettingsController>().settings;
      final bytes = await InvoiceService.invoicePdf(bill, settings);
      await Printing.sharePdf(bytes: bytes, filename: '${bill.invoiceNo}.pdf');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not share PDF invoice: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cu = widget.customer;
    return AlertDialog(
      title: Text(cu.name.isEmpty ? cu.phone : cu.name),
      content: SizedBox(
        width: 460,
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Phone: ${cu.phone}'),
              Text(
                  'Visits: ${cu.visits}   •   Total: ${rs(cu.totalSpent)}   •   ${kgText(cu.totalWeight)}'),
              if (cu.lastVisit != null)
                Text('Last visit: ${dateTimeFmt.format(cu.lastVisit!)}'),
              const SizedBox(height: 8),
              Wrap(spacing: 8, children: [
                if (_due > 0)
                  FilledButton.icon(
                      onPressed: _receive,
                      icon: const Icon(Icons.payments),
                      label: Text('Receive (due ${rs(_due)})')),
              ]),
              const Divider(),
              Flexible(
                child: FutureBuilder<List<Bill>>(
                  future: _bills,
                  builder: (_, snap) {
                    if (snap.connectionState != ConnectionState.done) {
                      return const Padding(
                          padding: EdgeInsets.all(16),
                          child: LinearProgressIndicator());
                    }
                    if (snap.hasError) return Text('${snap.error}');
                    final list = snap.data ?? [];
                    if (list.isEmpty) return const Text('No bills');
                    return ListView(shrinkWrap: true, children: [
                      for (final b in list)
                        ListTile(
                          dense: true,
                          title: Text('${b.invoiceNo}  •  ${rs(b.total)}'),
                          subtitle: Text(
                              '${dateTimeFmt.format(b.createdAt)}  •  ${kgText(b.totalWeight)}'),
                          trailing: IconButton(
                            tooltip: 'Send PDF invoice',
                            icon: const Icon(Icons.picture_as_pdf),
                            onPressed: () => _shareInvoice(b),
                          ),
                          onTap: () => showInvoiceDialog(context, b),
                        ),
                    ]);
                  },
                ),
              ),
            ]),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context), child: const Text('Close'))
      ],
    );
  }
}
