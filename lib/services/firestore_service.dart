import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/bill.dart';
import '../models/customer.dart';
import '../models/offer.dart';
import '../models/shop_settings.dart';

/// Data layout
///   customers/{phone}                 <- one document per phone number (id = phone)
///   customers/{phone}/bills/{invoice} <- every bill of that customer
///   offers/{id}
///   settings/shop      (shop details, rate per kg)
///   settings/counter   (last invoice number)
class FirestoreService {
  final _db = FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _customers => _db.collection('customers');

  // ---------- Settings ----------
  Stream<ShopSettings> settings() => _db.collection('settings').doc('shop').snapshots().map(
      (d) => d.exists ? ShopSettings.fromMap(d.data()!) : ShopSettings());

  Future<void> saveSettings(ShopSettings s) =>
      _db.collection('settings').doc('shop').set(s.toMap(), SetOptions(merge: true));

  // ---------- Offers ----------
  Stream<List<Offer>> offers() => _db.collection('offers').snapshots().map(
      (s) => s.docs.map((d) => Offer.fromMap(d.id, d.data())).toList());

  Future<void> saveOffer(Offer o) async {
    if (o.id.isEmpty) {
      await _db.collection('offers').add(o.toMap());
    } else {
      await _db.collection('offers').doc(o.id).set(o.toMap());
    }
  }

  Future<void> deleteOffer(String id) => _db.collection('offers').doc(id).delete();

  // ---------- Customers ----------
  /// O(1) lookup: the phone number IS the document id, so no query/scan is needed.
  Future<Customer?> getCustomer(String phone) async {
    final d = await _customers.doc(phone).get();
    return d.exists ? Customer.fromMap(d.id, d.data()!) : null;
  }

  Future<List<Customer>> recentCustomers() async {
    final s = await _customers.orderBy('lastVisit', descending: true).limit(30).get();
    return s.docs.map((d) => Customer.fromMap(d.id, d.data())).toList();
  }

  /// Prefix search on the indexed document id (digits) or indexed nameLower (text).
  Future<List<Customer>> searchCustomers(String q) async {
    q = q.trim();
    if (q.isEmpty) return recentCustomers();
    Query<Map<String, dynamic>> query;
    if (RegExp(r'^\d+$').hasMatch(q)) {
      query = _customers
          .where(FieldPath.documentId, isGreaterThanOrEqualTo: q)
          .where(FieldPath.documentId, isLessThan: '$q\uf8ff');
    } else {
      final l = q.toLowerCase();
      query = _customers
          .where('nameLower', isGreaterThanOrEqualTo: l)
          .where('nameLower', isLessThan: '$l\uf8ff');
    }
    final s = await query.limit(25).get();
    return s.docs.map((d) => Customer.fromMap(d.id, d.data())).toList();
  }

  Future<void> receivePayment(String phone, double amount) =>
      _customers.doc(phone).update({'due': FieldValue.increment(-amount)});

  // ---------- Bills ----------
  /// Atomic: next invoice number + bill under customers/{phone}/bills + customer totals.
  Future<Bill> saveBill(Bill draft) {
    final cRef = _customers.doc(draft.phoneId);
    final counterRef = _db.collection('settings').doc('counter');
    return _db.runTransaction<Bill>((tx) async {
      final counter = await tx.get(counterRef);
      final cust = await tx.get(cRef);
      final next = ((counter.data()?['lastInvoice'] ?? 0) as num).toInt() + 1;
      draft.invoiceNo = 'INV-${next.toString().padLeft(5, '0')}';

      tx.set(cRef.collection('bills').doc(draft.invoiceNo), draft.toMap());

      final name = draft.customerName.trim();
      final stats = {
        'totalSpent': FieldValue.increment(draft.total),
        'totalWeight': FieldValue.increment(draft.totalWeight),
        'due': FieldValue.increment(draft.balance),
        'visits': FieldValue.increment(1),
        'lastVisit': Timestamp.fromDate(draft.createdAt),
      };
      if (cust.exists) {
        tx.update(cRef, {
          ...stats,
          if (name.isNotEmpty && name != 'Walk-in') ...{
            'name': name,
            'nameLower': name.toLowerCase(),
          },
        });
      } else {
        tx.set(cRef, {
          ...stats,
          'phone': draft.phone,
          'name': name,
          'nameLower': name.toLowerCase(),
          'createdAt': Timestamp.fromDate(draft.createdAt),
        });
      }
      tx.set(counterRef, {'lastInvoice': next});
      return draft;
    });
  }

  /// Date-range query. With [phone] it reads only that customer's sub-collection;
  /// without it, it reads all customers' bills through a collection-group query.
  // Future<List<Bill>> fetchBills({
  //   required DateTime from,
  //   required DateTime to,
  //   String phone = '',
  //   int limit = 1000,
  // }) async {
  //   final Query<Map<String, dynamic>> base = phone.isNotEmpty
  //       ? _customers.doc(phone).collection('bills')
  //       : _db.collectionGroup('bills');
  //   final snap = await base
  //       .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(from))
  //       .where('createdAt', isLessThan: Timestamp.fromDate(to))
  //       .orderBy('createdAt', descending: true)
  //       .limit(limit)
  //       .get();
  //   return snap.docs.map((d) => Bill.fromMap(d.id, d.data())).toList();
  // }

  
Future<List<Bill>> fetchBills({
  required DateTime from,
  required DateTime to,
  String phone = '',
  int limit = 1000,
}) async {
  final Query<Map<String, dynamic>> base = phone.isNotEmpty
      ? _customers.doc(phone).collection('bills')
      : _db.collectionGroup('bills');

  try {
    final snap = await base
        .where(
          'createdAt',
          isGreaterThanOrEqualTo: Timestamp.fromDate(from),
        )
        .where(
          'createdAt',
          isLessThan: Timestamp.fromDate(to),
        )
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .get();

    return snap.docs
        .map((d) => Bill.fromMap(d.id, d.data()))
        .toList();
  } on FirebaseException catch (e) {
    debugPrint('fetchBills failed: ${e.code} - ${e.message}');
    rethrow;
  }
}

}
