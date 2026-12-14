import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/shop_settings.dart';
import '../services/firestore_service.dart';

class SettingsController extends ChangeNotifier {
  SettingsController(this._service) {
    _sub = _service.settings().listen((s) {
      settings = s;
      loaded = true;
      notifyListeners();
    });
  }

  final FirestoreService _service;
  late final StreamSubscription _sub;
  ShopSettings settings = ShopSettings();
  bool loaded = false;

  Future<void> save(ShopSettings s) => _service.saveSettings(s);

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
