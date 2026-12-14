import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../controllers/billing_controller.dart';
import '../controllers/offer_controller.dart';
import '../controllers/settings_controller.dart';
import '../utils/format.dart';
import 'invoice_dialog.dart';

class BillingView extends StatefulWidget {
  const BillingView({super.key});
  @override
  State<BillingView> createState() => _BillingViewState();
}

class _BillingViewState extends State<BillingView> {
  final _phone = TextEditingController();
  final _name = TextEditingController();
  final _itemName = TextEditingController();
  final _value = TextEditingController();
  final _extra = TextEditingController();
  final _paid = TextEditingController();
  bool _byWeight = false;

  static final _num = FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'));

  void _add(BillingController c) {
    final v = double.tryParse(_value.text.trim());
    if (v == null || v <= 0) return;
    if (_byWeight) {
      c.addItem(_itemName.text.trim(), weight: v);
    } else {
      c.addItem(_itemName.text.trim(), amount: v);
    }
    _itemName.clear();
    _value.clear();
    setState(() {});
  }

  Future<void> _onPhone(BillingController c, String raw) async {
    final p = normalizePhone(raw);
    c.setPhone(p);
    if (p.length == 10) {
      final cust = await c.lookup(p);
      if (cust != null && mounted) {
        _name.text = cust.name;
        c.name = cust.name;
      }
    }
  }

  Future<void> _save(BillingController c) async {
    final bill = await c.saveBill();
    if (!mounted) return;
    if (bill == null) {
      if (c.error != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(c.error!)));
      }
      return;
    }
    _phone.clear();
    _name.clear();
    _extra.clear();
    _paid.clear();
    await showInvoiceDialog(context, bill);
  }

  Widget _customerCard(BillingController c) {
    final cust = c.customer;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Customer', style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      Wrap(spacing: 12, runSpacing: 12, children: [
        SizedBox(
            width: 220,
            child: TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              inputFormatters: [LengthLimitingTextInputFormatter(14)],
              onChanged: (v) => _onPhone(c, v),
              decoration: const InputDecoration(
                  labelText: 'Phone (10 digits)',
                  prefixIcon: Icon(Icons.phone)),
            )),
        SizedBox(
            width: 260,
            child: TextField(
              controller: _name,
              onChanged: (v) => c.name = v,
              decoration: const InputDecoration(labelText: 'Name (optional)'),
            )),
      ]),
      if (cust != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Chip(
            avatar: const Icon(Icons.verified_user, size: 18),
            label: Text('Returning customer • ${cust.visits} visits • '
                'spent ${rs(cust.totalSpent)}'
                '${cust.due > 0 ? ' • DUE ${rs(cust.due)}' : ''}'),
          ),
        ),
    ]);
  }

  Widget _entryPanel(BillingController c) {
    final v = double.tryParse(_value.text.trim());
    String? conv;
    if (v != null && v > 0) {
      conv = _byWeight ? '= ${rs(v * c.rate)}' : '= ${kgText(v / c.rate)}';
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _customerCard(c),
      const SizedBox(height: 24),
      Text('Add items', style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      SegmentedButton<bool>(
        segments: const [
          ButtonSegment(
              value: true,
              label: Text('By weight (kg)'),
              icon: Icon(Icons.scale)),
          ButtonSegment(
              value: false,
              label: Text('By amount (₹)'),
              icon: Icon(Icons.currency_rupee)),
        ],
        selected: {_byWeight},
        onSelectionChanged: (s) => setState(() {
          _byWeight = s.first;
          _value.clear();
        }),
      ),
      const SizedBox(height: 12),
      Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
                width: 200,
                child: TextField(
                    controller: _itemName,
                    decoration:
                        const InputDecoration(labelText: 'Item (e.g. Kurti)'))),
            SizedBox(
                width: 150,
                child: TextField(
                  controller: _value,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [_num],
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => _add(c),
                  decoration: InputDecoration(
                      labelText: _byWeight ? 'Weight (kg)' : 'Amount (₹)',
                      helperText: conv ?? '@ ${rs(c.rate)}/kg'),
                )),
            FilledButton.icon(
                onPressed: () => _add(c),
                icon: const Icon(Icons.add),
                label: const Text('Add')),
          ]),
      const SizedBox(height: 12),
      if (c.items.isEmpty)
        const Padding(
            padding: EdgeInsets.all(16), child: Text('No items added yet'))
      else
        Card(
          child: Column(children: [
            for (var i = 0; i < c.items.length; i++)
              ListTile(
                dense: true,
                leading: CircleAvatar(radius: 14, child: Text('${i + 1}')),
                title: Text(c.items[i].name),
                subtitle: Text(
                    '${kgText(c.items[i].weightKg)}  •  ${rs(c.items[i].amount)}'),
                trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => c.removeItem(i)),
              ),
          ]),
        ),
    ]);
  }

  Widget _row(String l, String v, {bool bold = false, Color? color}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child:
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Flexible(
              child: Text(l,
                  style: TextStyle(fontWeight: bold ? FontWeight.bold : null))),
          Text(v,
              style: TextStyle(
                  fontWeight: bold ? FontWeight.bold : null,
                  fontSize: bold ? 22 : null,
                  color: color)),
        ]),
      );

  Widget _summaryPanel(BillingController c, OfferController oc) {
    final a = c.applied;
    final hint = c.hint;
    final active = oc.offers.where((o) => o.active).toList();
    final valid = ['auto', 'none', ...active.map((o) => o.id)];
    final sel = valid.contains(c.selectedOffer) ? c.selectedOffer : 'auto';
    final green = Colors.green.shade700;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Bill Summary', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: sel,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Offer'),
            items: [
              const DropdownMenuItem(
                  value: 'auto', child: Text('Auto (best offer)')),
              const DropdownMenuItem(value: 'none', child: Text('No offer')),
              for (final o in active)
                DropdownMenuItem(value: o.id, child: Text(o.name)),
            ],
            onChanged: (v) => c.selectOffer(v ?? 'auto'),
          ),
          const SizedBox(height: 12),
          if (hint != null)
            Container(
              padding: const EdgeInsets.all(10),
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                  color: Colors.amber.shade100,
                  borderRadius: BorderRadius.circular(8)),
              child: Row(children: [
                const Icon(Icons.card_giftcard,
                    size: 18, color: Colors.black87),
                const SizedBox(width: 8),
                Expanded(
                    child: Text(hint,
                        style: const TextStyle(color: Colors.black87))),
              ]),
            ),
          _row('Total weight', kgText(c.totalWeight)),
          _row('Rate', '${rs(c.rate)} / kg'),
          _row('Subtotal', rs(c.subtotal)),
          if (a.offer != null) ...[
            _row('Offer: ${a.offer!.name}', '- ${rs(a.result.discount)}',
                color: green),
            if (a.result.freeKg > 0)
              _row('Free weight', kgText(a.result.freeKg), color: green),
          ],
          const SizedBox(height: 8),
          TextField(
            controller: _extra,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [_num],
            onChanged: (v) => c.setExtra(double.tryParse(v) ?? 0),
            decoration: const InputDecoration(
                labelText: 'Extra discount (₹)', isDense: true),
          ),
          if (c.extra > 0) _row('Discount', '- ${rs(c.extra)}', color: green),
          if (c.gst > 0) _row('GST (${c.gstPercent}%)', rs(c.gst)),
          if (c.roundOff.abs() > 0.001) _row('Round off', rs(c.roundOff)),
          const Divider(),
          _row('TOTAL', rs(c.total), bold: true),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'Cash', label: Text('Cash')),
              ButtonSegment(value: 'UPI', label: Text('UPI')),
              ButtonSegment(value: 'Card', label: Text('Card')),
            ],
            selected: {c.paymentMode},
            onSelectionChanged: (s) => c.setPayment(s.first),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _paid,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [_num],
            onChanged: (v) => c.setPaid(double.tryParse(v)),
            decoration: const InputDecoration(
                labelText: 'Amount received (blank = full)', isDense: true),
          ),
          if (c.balance > 0)
            _row('Balance due', rs(c.balance),
                bold: true, color: Colors.red.shade700),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: c.items.isEmpty || c.saving ? null : () => _save(c),
            icon: c.saving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.save),
            label: const Text('Save & Generate Invoice'),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<BillingController>();
    final oc = context.watch<OfferController>();
    context.watch<SettingsController>();
    return LayoutBuilder(builder: (context, box) {
      if (box.maxWidth >= 800) {
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
              flex: 3,
              child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16), child: _entryPanel(c))),
          Expanded(
              flex: 2,
              child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: _summaryPanel(c, oc))),
        ]);
      }
      return SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Column(children: [
          _entryPanel(c),
          const SizedBox(height: 16),
          _summaryPanel(c, oc)
        ]),
      );
    });
  }
}
