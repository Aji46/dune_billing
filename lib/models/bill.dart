import 'package:cloud_firestore/cloud_firestore.dart';

class BillItem {
  final String name;
  final double weightKg;
  final double amount;
  BillItem(this.name, this.weightKg, this.amount);

  Map<String, dynamic> toMap() =>
      {'name': name, 'weightKg': weightKg, 'amount': amount};
  factory BillItem.fromMap(Map<String, dynamic> m) => BillItem(m['name'] ?? '',
      (m['weightKg'] ?? 0).toDouble(), (m['amount'] ?? 0).toDouble());
}

/// Stored at customers/{phone}/bills/{invoiceNo}
class Bill {
  String invoiceNo;
  final String customerName;
  final String phone; // '' for walk-in
  final List<BillItem> items;
  final double totalWeight, rate, subtotal;
  final String offerName;
  final String offerDetails;
  final double freeKg, offerDiscount, extraDiscount;
  final double gstPercent, gst, roundOff, total;
  final String paymentMode;
  final double paid, balance;
  final DateTime createdAt;

  Bill({
    this.invoiceNo = '',
    required this.customerName,
    required this.phone,
    required this.items,
    required this.totalWeight,
    required this.rate,
    required this.subtotal,
    required this.offerName,
    this.offerDetails = '',
    required this.freeKg,
    required this.offerDiscount,
    required this.extraDiscount,
    required this.gstPercent,
    required this.gst,
    required this.roundOff,
    required this.total,
    required this.paymentMode,
    required this.paid,
    required this.balance,
    required this.createdAt,
  });

  String get phoneId => phone.isEmpty ? 'walkin' : phone;
  double get totalDiscount => offerDiscount + extraDiscount;

  Map<String, dynamic> toMap() => {
        'invoiceNo': invoiceNo,
        'customerName': customerName,
        'phone': phone,
        'items': items.map((e) => e.toMap()).toList(),
        'totalWeight': totalWeight,
        'rate': rate,
        'subtotal': subtotal,
        'offerName': offerName,
        'offerDetails': offerDetails,
        'freeKg': freeKg,
        'offerDiscount': offerDiscount,
        'extraDiscount': extraDiscount,
        'gstPercent': gstPercent,
        'gst': gst,
        'roundOff': roundOff,
        'total': total,
        'paymentMode': paymentMode,
        'paid': paid,
        'balance': balance,
        'createdAt': Timestamp.fromDate(createdAt),
      };

  factory Bill.fromMap(String id, Map<String, dynamic> m) => Bill(
        invoiceNo: m['invoiceNo'] ?? id,
        customerName: m['customerName'] ?? '',
        phone: m['phone'] ?? '',
        items: ((m['items'] ?? []) as List)
            .map((e) => BillItem.fromMap(Map<String, dynamic>.from(e)))
            .toList(),
        totalWeight: (m['totalWeight'] ?? 0).toDouble(),
        rate: (m['rate'] ?? 0).toDouble(),
        subtotal: (m['subtotal'] ?? 0).toDouble(),
        offerName: m['offerName'] ?? '',
        offerDetails: m['offerDetails'] ?? '',
        freeKg: (m['freeKg'] ?? 0).toDouble(),
        offerDiscount: (m['offerDiscount'] ?? 0).toDouble(),
        extraDiscount: (m['extraDiscount'] ?? 0).toDouble(),
        gstPercent: (m['gstPercent'] ?? 0).toDouble(),
        gst: (m['gst'] ?? 0).toDouble(),
        roundOff: (m['roundOff'] ?? 0).toDouble(),
        total: (m['total'] ?? 0).toDouble(),
        paymentMode: m['paymentMode'] ?? 'Cash',
        paid: (m['paid'] ?? 0).toDouble(),
        balance: (m['balance'] ?? 0).toDouble(),
        createdAt: (m['createdAt'] as Timestamp).toDate(),
      );
}
