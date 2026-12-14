enum OfferType { freeWeight, percent, flat }

class OfferResult {
  final double discount; // in rupees
  final double freeKg;
  const OfferResult(this.discount, this.freeKg);
}

class Offer {
  String id;
  String name;
  OfferType type;
  double buyKg; // freeWeight: buy X kg | percent/flat: minimum kg
  double value; // freeWeight: free kg | percent: % | flat: rupees off
  bool repeat; // freeWeight only: repeat for every X kg
  bool active;

  Offer({
    this.id = '',
    required this.name,
    required this.type,
    required this.buyKg,
    required this.value,
    this.repeat = false,
    this.active = true,
  });

  factory Offer.fromMap(String id, Map<String, dynamic> m) => Offer(
        id: id,
        name: m['name'] ?? '',
        type: OfferType.values.firstWhere((t) => t.name == m['type'],
            orElse: () => OfferType.freeWeight),
        buyKg: (m['buyKg'] ?? 0).toDouble(),
        value: (m['value'] ?? 0).toDouble(),
        repeat: m['repeat'] ?? false,
        active: m['active'] ?? true,
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'type': type.name,
        'buyKg': buyKg,
        'value': value,
        'repeat': repeat,
        'active': active,
      };

  String get description {
    switch (type) {
      case OfferType.freeWeight:
        return 'Buy $buyKg kg, get $value kg free${repeat ? ' (repeats)' : ''}';
      case OfferType.percent:
        return '$value% off on $buyKg kg or more';
      case OfferType.flat:
        return '₹$value off on $buyKg kg or more';
    }
  }

  /// Calculates discount for a given scale weight (kg) and rate per kg.
  OfferResult evaluate(double weight, double rate) {
    final subtotal = weight * rate;
    double discount = 0, freeKg = 0;
    switch (type) {
      case OfferType.freeWeight:
        final unit = buyKg + value; // 5 paid + 0.5 free = 5.5 kg on the scale
        if (unit > 0 && weight + 1e-9 >= unit) {
          final cycles = repeat ? ((weight + 1e-9) / unit).floor() : 1;
          freeKg = cycles * value;
          discount = freeKg * rate;
        }
        break;
      case OfferType.percent:
        if (weight + 1e-9 >= buyKg) discount = subtotal * value / 100;
        break;
      case OfferType.flat:
        if (weight + 1e-9 >= buyKg) discount = value;
        break;
    }
    if (discount > subtotal) discount = subtotal;
    return OfferResult(discount, freeKg);
  }
}
