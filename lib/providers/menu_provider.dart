import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/menu_item.dart';
import '../services/firestore_service.dart';

class MenuProvider extends ChangeNotifier {
  MenuProvider(this._fs) {
    _listen();
  }

  final FirestoreService _fs;
  StreamSubscription<List<MenuItem>>? _sub;

  List<MenuItem> items = [];
  bool loading = true;
  String? error;

  void _listen() {
    _sub = _fs.menuStream().listen(
      (data) {
        items = data;
        loading = false;
        error = null;
        notifyListeners();
      },
      onError: (e) {
        error = e.toString();
        loading = false;
        notifyListeners();
      },
    );
  }

  void refresh() {
    _sub?.cancel();
    loading = true;
    error = null;
    notifyListeners();
    _listen();
  }

  Future<void> setAvailability(String id, bool value) async {
    await _fs.setAvailability(id, value);
  }

  Future<void> setDiscountedPrice(String id, double? price) async {
    await _fs.setDiscountedPrice(id, price);
  }

  Future<void> saveMenuItem(MenuItemDraft draft) async {
    await _fs.saveMenuItem(draft);
  }

  Future<void> deleteMenuItem(String id) async {
    await _fs.deleteMenuItem(id);
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
