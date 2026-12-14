import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import '../models/bill.dart';
import '../models/customer.dart';
import '../models/offer.dart';
import '../services/firestore_service.dart';
import 'offer_controller.dart';
import 'settings_controller.dart';

class BillingController extends ChangeNotifier {
  BillingController(this._service, this._offers, this._settings) {
    _offers.addListener(notifyListeners);
    _settings.addListener(notifyListeners);
  }

  final FirestoreService _service;
  final OfferController _offers;
  final SettingsController _settings;

  String phone = '';
  String name = '';
  Customer? customer; // existing customer found by phone
  final List<BillItem> items = [];
  String selectedOffer = 'auto'; // 'auto' | 'none' | offerId
  double extraDiscount = 0;
  String paymentMode = 'Cash';
  double? paidInput; // null = paid in full
  bool saving = false;
  String? error;

  double get rate => _settings.settings.ratePerKg;
  double get gstPercent => _settings.settings.gstPercent;

  // ---------- customer ----------
  void setPhone(String p) {
    phone = p;
    if (p.length != 10 && customer != null) customer = null;
    notifyListeners();
  }

  Future<Customer?> lookup(String p) async {
    try {
      customer = await _service.getCustomer(p);
    } catch (_) {
      customer = null;
    }
    notifyListeners();
    return customer;
  }

  // ---------- items ----------
  /// Give either [weight] (kg) or [amount] (₹). The other is derived from the rate.
  void addItem(String itemName, {double? weight, double? amount}) {
    final w = weight ?? (amount! / rate);
    final a = amount ?? (weight! * rate);
    items.add(BillItem(
        itemName.isEmpty ? 'Item ${items.length + 1}' : itemName, w, a));
    notifyListeners();
  }

  void removeItem(int i) {
    items.removeAt(i);
    notifyListeners();
  }

  // ---------- totals ----------
  double get totalWeight => items.fold(0.0, (s, i) => s + i.weightKg);
  double get subtotal => items.fold(0.0, (s, i) => s + i.amount);

  List<Offer> get _candidates {
    final active = _offers.offers.where((o) => o.active).toList();
    if (selectedOffer == 'none') return [];
    if (selectedOffer == 'auto') return active;
    return active.where((o) => o.id == selectedOffer).toList();
  }

  ({Offer? offer, OfferResult result}) get applied {
    Offer? best;
    var bestR = const OfferResult(0, 0);
    for (final o in _candidates) {
      final r = o.evaluate(totalWeight, rate);
      if (r.discount > bestR.discount) {
        best = o;
        bestR = r;
      }
    }
    return (offer: best, result: bestR);
  }

  double get offerDiscount => applied.result.discount;
  double get extra =>
      math.min(extraDiscount, math.max(0, subtotal - offerDiscount));
  double get taxable => subtotal - offerDiscount - extra;
  double get gst => taxable * gstPercent / 100;
  double get rawTotal => taxable + gst;
  double get total => rawTotal.roundToDouble();
  double get roundOff => total - rawTotal;
  double get paid => math.min(paidInput ?? total, total);
  double get balance => total - paid;

  /// "Add 0.50 kg more to get 0.5 kg free"
  String? get hint {
    if (totalWeight <= 0) return null;
    final o = applied.offer ??
        _candidates.where((e) => e.type == OfferType.freeWeight).firstOrNull;
    if (o == null || o.type != OfferType.freeWeight) return null;
    final unit = o.buyKg + o.value;
    if (unit <= 0) return null;
    final cycles = totalWeight + 1e-9 >= unit
        ? (o.repeat ? ((totalWeight + 1e-9) / unit).floor() : 1)
        : 0;
    if (!o.repeat && cycles >= 1) return null;
    final need = (cycles + 1) * unit - totalWeight;
    return 'Add ${need.toStringAsFixed(2)} kg more to get ${o.value} kg free (${o.name})';
  }

  // ---------- setters ----------
  void selectOffer(String v) {
    selectedOffer = v;
    notifyListeners();
  }

  void setExtra(double v) {
    extraDiscount = v;
    notifyListeners();
  }

  void setPayment(String m) {
    paymentMode = m;
    notifyListeners();
  }

  void setPaid(double? v) {
    paidInput = v;
    notifyListeners();
  }

  // ---------- save ----------
  Future<Bill?> saveBill() async {
    if (items.isEmpty) return null;
    if (phone.isNotEmpty && phone.length != 10) {
      error =
          'Enter a valid 10-digit phone number (or leave empty for walk-in)';
      notifyListeners();
      return null;
    }
    saving = true;
    error = null;
    notifyListeners();
    final a = applied;
    final draft = Bill(
      customerName: name.trim().isEmpty ? 'Walk-in' : name.trim(),
      phone: phone,
      items: List.of(items),
      totalWeight: totalWeight,
      rate: rate,
      subtotal: subtotal,
      offerName: a.offer?.name ?? '',
      offerDetails: a.offer?.description ?? '',
      freeKg: a.result.freeKg,
      offerDiscount: a.result.discount,
      extraDiscount: extra,
      gstPercent: gstPercent,
      gst: gst,
      roundOff: roundOff,
      total: total,
      paymentMode: paymentMode,
      paid: paid,
      balance: balance,
      createdAt: DateTime.now(),
    );
    try {
      final saved = await _service.saveBill(draft);
      reset();
      return saved;
    } catch (e) {
      error = '$e';
      return null;
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  void reset() {
    items.clear();
    phone = '';
    name = '';
    customer = null;
    selectedOffer = 'auto';
    extraDiscount = 0;
    paidInput = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _offers.removeListener(notifyListeners);
    _settings.removeListener(notifyListeners);
    super.dispose();
  }
}
