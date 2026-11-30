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
  Future<void>? _refreshing;
  Completer<void>? _refreshCompleter;

  List<MenuItem> items = [];
  bool loading = true;
  String? error;

  void _listen({VoidCallback? onFirstEvent}) {
    _sub = _fs.menuStream().listen(
      (data) {
        items = data;
        loading = false;
        error = null;
        notifyListeners();
        onFirstEvent?.call();
      },
      onError: (e) {
        error = e.toString();
        loading = false;
        notifyListeners();
        onFirstEvent?.call();
      },
    );
  }

  Future<void> refresh() {
    final refreshing = _refreshing;
    if (refreshing != null) return refreshing;

    final attempt = _restartStream();
    _refreshing = attempt;
    return attempt.whenComplete(() {
      if (identical(_refreshing, attempt)) _refreshing = null;
    });
  }

  Future<void> _restartStream() async {
    await _sub?.cancel();
    loading = true;
    error = null;
    notifyListeners();
    final firstEvent = Completer<void>();
    _refreshCompleter = firstEvent;
    _listen(
      onFirstEvent: () {
        if (!firstEvent.isCompleted) firstEvent.complete();
      },
    );
    await firstEvent.future;
    if (identical(_refreshCompleter, firstEvent)) _refreshCompleter = null;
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
    if (!(_refreshCompleter?.isCompleted ?? true)) {
      _refreshCompleter!.complete();
    }
    _sub?.cancel();
    super.dispose();
  }
}
