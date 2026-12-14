import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/customer.dart';
import '../services/firestore_service.dart';

class CustomerController extends ChangeNotifier {
  CustomerController(this._service);
  final FirestoreService _service;

  List<Customer> results = [];
  bool loading = false;
  String? error;
  Timer? _debounce;

  void search(String q, {bool immediate = false}) {
    _debounce?.cancel();
    _debounce = Timer(Duration(milliseconds: immediate ? 0 : 350), () async {
      loading = true;
      error = null;
      notifyListeners();
      try {
        results = await _service.searchCustomers(q);
      } catch (e) {
        error = '$e';
      }
      loading = false;
      notifyListeners();
    });
  }

  Future<void> receivePayment(Customer c, double amount) async {
    await _service.receivePayment(c.phone, amount);
  }
}
