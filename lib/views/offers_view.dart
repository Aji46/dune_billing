import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controllers/offer_controller.dart';
import '../models/offer.dart';

class OffersView extends StatelessWidget {
  const OffersView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<OfferController>();
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(context, c),
        icon: const Icon(Icons.add),
        label: const Text('New Offer'),
      ),
      body: c.offers.isEmpty
          ? const Center(child: Text('No offers yet. Tap "New Offer" to create one.'))
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 700),
                child: ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, 90), children: [
                  for (final o in c.offers)
                    Card(
                      child: ListTile(
                        title: Text(o.name),
                        subtitle: Text(o.description),
                        onTap: () => _openForm(context, c, o),
                        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                          Switch(value: o.active, onChanged: (v) => c.toggle(o, v)),
                          IconButton(
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => c.delete(o)),
                        ]),
                      ),
                    ),
                ]),
              ),
            ),
    );
  }

  Future<void> _openForm(BuildContext context, OfferController c, [Offer? existing]) async {
    final result = await showDialog<Offer>(
        context: context, builder: (_) => _OfferForm(existing: existing));
    if (result != null) await c.save(result);
  }
}

class _OfferForm extends StatefulWidget {
  final Offer? existing;
  const _OfferForm({this.existing});
  @override
  State<_OfferForm> createState() => _OfferFormState();
}

class _OfferFormState extends State<_OfferForm> {
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late final _buy = TextEditingController(text: '${widget.existing?.buyKg ?? 5}');
  late final _val = TextEditingController(text: '${widget.existing?.value ?? 0.5}');
  late OfferType _type = widget.existing?.type ?? OfferType.freeWeight;
  late bool _repeat = widget.existing?.repeat ?? false;
  late bool _active = widget.existing?.active ?? true;

  String get _buyLabel =>
      _type == OfferType.freeWeight ? 'Buy (kg)' : 'Minimum weight (kg)';
  String get _valLabel => switch (_type) {
        OfferType.freeWeight => 'Free (kg)',
        OfferType.percent => 'Discount (%)',
        OfferType.flat => 'Discount (₹)',
      };

  @override
  Widget build(BuildContext context) {
    const num = TextInputType.numberWithOptions(decimal: true);
    return AlertDialog(
      title: Text(widget.existing == null ? 'New Offer' : 'Edit Offer'),
      content: SizedBox(
        width: 380,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: _name, decoration: const InputDecoration(labelText: 'Offer name')),
            const SizedBox(height: 12),
            DropdownButtonFormField<OfferType>(
              value: _type,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Offer type'),
              items: const [
                DropdownMenuItem(value: OfferType.freeWeight, child: Text('Free weight (Buy X kg get Y kg free)')),
                DropdownMenuItem(value: OfferType.percent, child: Text('Percentage off')),
                DropdownMenuItem(value: OfferType.flat, child: Text('Flat ₹ off')),
              ],
              onChanged: (v) => setState(() => _type = v!),
            ),
            const SizedBox(height: 12),
            TextField(controller: _buy, keyboardType: num, decoration: InputDecoration(labelText: _buyLabel)),
            const SizedBox(height: 12),
            TextField(controller: _val, keyboardType: num, decoration: InputDecoration(labelText: _valLabel)),
            if (_type == OfferType.freeWeight)
              SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Repeat for every X kg'),
                  value: _repeat,
                  onChanged: (v) => setState(() => _repeat = v)),
            SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Active'),
                value: _active,
                onChanged: (v) => setState(() => _active = v)),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            final buy = double.tryParse(_buy.text);
            final val = double.tryParse(_val.text);
            if (_name.text.trim().isEmpty || buy == null || val == null) return;
            Navigator.pop(
                context,
                Offer(
                  id: widget.existing?.id ?? '',
                  name: _name.text.trim(),
                  type: _type,
                  buyKg: buy,
                  value: val,
                  repeat: _repeat,
                  active: _active,
                ));
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
