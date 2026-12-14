class ShopSettings {
  String shopName, address, phone, whatsapp, gstin, countryCode, footer;
  double ratePerKg, gstPercent;

  ShopSettings({
    this.shopName = 'Dune Surplus',
    this.address = '',
    this.phone = '',
    this.whatsapp = '8943381295',
    this.gstin = '',
    this.countryCode = '91',
    this.footer = 'Thank you! Visit again.',
    this.ratePerKg = 899,
    this.gstPercent = 0,
  });

  factory ShopSettings.fromMap(Map<String, dynamic> m) => ShopSettings(
        shopName: m['shopName'] ?? 'Dune Surplus',
        address: m['address'] ?? '',
        phone: m['phone'] ?? '',
        whatsapp: m['whatsapp'] ?? '8943381295',
        gstin: m['gstin'] ?? '',
        countryCode: m['countryCode'] ?? '91',
        footer: m['footer'] ?? 'Thank you! Visit again.',
        ratePerKg: (m['ratePerKg'] ?? 899).toDouble(),
        gstPercent: (m['gstPercent'] ?? 0).toDouble(),
      );

  Map<String, dynamic> toMap() => {
        'shopName': shopName,
        'address': address,
        'phone': phone,
        'whatsapp': whatsapp,
        'gstin': gstin,
        'countryCode': countryCode,
        'footer': footer,
        'ratePerKg': ratePerKg,
        'gstPercent': gstPercent,
      };
}
