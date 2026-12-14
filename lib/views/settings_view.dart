import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controllers/settings_controller.dart';
import '../models/shop_settings.dart';

class SettingsView extends StatefulWidget {
  const SettingsView({super.key});
  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  final _f = <String, TextEditingController>{
    for (final k in ['shopName', 'address', 'phone', 'whatsapp', 'gstin', 'countryCode', 'ratePerKg', 'gstPercent', 'footer'])
      k: TextEditingController()
  };
  bool _filled = false;

  void _fill(ShopSettings s) {
    _f['shopName']!.text = s.shopName;
    _f['address']!.text = s.address;
    _f['phone']!.text = s.phone;
    _f['whatsapp']!.text = s.whatsapp;
    _f['gstin']!.text = s.gstin;
    _f['countryCode']!.text = s.countryCode;
    _f['ratePerKg']!.text = s.ratePerKg.toStringAsFixed(0);
    _f['gstPercent']!.text = '${s.gstPercent}';
    _f['footer']!.text = s.footer;
  }

  Widget _field(String key, String label, {bool number = false, int lines = 1}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: _f[key],
          maxLines: lines,
          keyboardType: number ? const TextInputType.numberWithOptions(decimal: true) : null,
          decoration: InputDecoration(labelText: label),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final sc = context.watch<SettingsController>();
    if (!_filled && sc.loaded) {
      _fill(sc.settings);
      _filled = true;
    }
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Text('Shop settings', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          _field('shopName', 'Shop name'),
          _field('address', 'Address', lines: 2),
          _field('phone', 'Shop phone'),
          _field('whatsapp', 'Shop WhatsApp number (10 digits)'),
          _field('countryCode', 'Country code (91 for India)'),
          _field('gstin', 'GSTIN (optional)'),
          _field('ratePerKg', 'Price per kg (₹)', number: true),
          _field('gstPercent', 'GST % (0 = no GST)', number: true),
          _field('footer', 'Invoice footer message'),
          FilledButton.icon(
            icon: const Icon(Icons.save),
            label: const Text('Save settings'),
            onPressed: () async {
              final s = ShopSettings(
                shopName: _f['shopName']!.text.trim(),
                address: _f['address']!.text.trim(),
                phone: _f['phone']!.text.trim(),
                whatsapp: _f['whatsapp']!.text.trim(),
                gstin: _f['gstin']!.text.trim(),
                countryCode: _f['countryCode']!.text.trim(),
                footer: _f['footer']!.text.trim(),
                ratePerKg: double.tryParse(_f['ratePerKg']!.text) ?? 899,
                gstPercent: double.tryParse(_f['gstPercent']!.text) ?? 0,
              );
              await sc.save(s);
              if (context.mounted) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(const SnackBar(content: Text('Settings saved')));
              }
            },
          ),
        ]),
      ),
    );
  }
}
