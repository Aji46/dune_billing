import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/offer.dart';
import '../services/firestore_service.dart';

class OfferController extends ChangeNotifier {
  OfferController(this._service) {
    _sub = _service.offers().listen((list) {
      offers = list;
      notifyListeners();
    });
  }

  final FirestoreService _service;
  late final StreamSubscription _sub;
  List<Offer> offers = [];

  Future<void> save(Offer o) => _service.saveOffer(o);
  Future<void> delete(Offer o) => _service.deleteOffer(o.id);
  Future<void> toggle(Offer o, bool v) {
    o.active = v;
    return _service.saveOffer(o);
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
