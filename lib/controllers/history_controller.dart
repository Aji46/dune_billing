import 'package:flutter/foundation.dart';
import '../models/bill.dart';
import '../services/firestore_service.dart';
import '../utils/format.dart';

class HistoryController extends ChangeNotifier {
  HistoryController(this._service) {
    today(load: false);
  }
  final FirestoreService _service;

  late DateTime from;
  late DateTime to; // exclusive
  String preset = 'today';
  String phone = ''; // server-side filter (customer sub-collection)
  String payment = 'All'; // client-side
  String offerFilter = 'All'; // All | With offer | No offer
  List<Bill> all = [];
  bool loading = false;
  String? error;

  DateTime _d(DateTime d) => DateTime(d.year, d.month, d.day);

  void today({bool load = true}) {
    final n = _d(DateTime.now());
    _set('today', n, n.add(const Duration(days: 1)), load);
  }

  void last7() {
    final n = _d(DateTime.now());
    _set('7days', n.subtract(const Duration(days: 6)), n.add(const Duration(days: 1)), true);
  }

  void thisMonth() {
    final n = DateTime.now();
    _set('month', DateTime(n.year, n.month, 1), _d(n).add(const Duration(days: 1)), true);
  }

  void custom(DateTime start, DateTime endInclusive) =>
      _set('custom', _d(start), _d(endInclusive).add(const Duration(days: 1)), true);

  void _set(String p, DateTime f, DateTime t, bool load) {
    preset = p;
    from = f;
    to = t;
    if (load) this.load();
  }

  String get rangeLabel =>
      '${dateFmt.format(from)} - ${dateFmt.format(to.subtract(const Duration(days: 1)))}'
      '${phone.isNotEmpty ? '  |  Customer $phone' : ''}';

  void setPhone(String p) {
    phone = p;
    load();
  }

  void setPayment(String v) {
    payment = v;
    notifyListeners();
  }

  void setOfferFilter(String v) {
    offerFilter = v;
    notifyListeners();
  }

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      all = await _service.fetchBills(from: from, to: to, phone: phone, limit: 1000);
    } catch (e) {
      error = '$e';
      all = [];
    }
    loading = false;
    notifyListeners();
  }

  List<Bill> get bills => all.where((b) {
        if (payment != 'All' && b.paymentMode != payment) return false;
        if (offerFilter == 'With offer' && b.offerDiscount <= 0) return false;
        if (offerFilter == 'No offer' && b.offerDiscount > 0) return false;
        return true;
      }).toList();

  double get totalSales => bills.fold(0.0, (s, b) => s + b.total);
  double get totalWeight => bills.fold(0.0, (s, b) => s + b.totalWeight);
  double get totalDiscount => bills.fold(0.0, (s, b) => s + b.totalDiscount);
  double get totalDue => bills.fold(0.0, (s, b) => s + b.balance);
}
