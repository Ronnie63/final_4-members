import 'package:flutter/foundation.dart';

import '../models/cart_line.dart';
import '../models/menu_item.dart';

class CartProvider extends ChangeNotifier {
  final Map<String, CartLine> _lines = {};

  List<CartLine> get lines => _lines.values.toList();
  int get count => _lines.values.fold(0, (sum, l) => sum + l.qty);
  double get total => _lines.values.fold(0.0, (sum, l) => sum + l.subtotal);
  bool get isEmpty => _lines.isEmpty;

  void add(MenuItem item, {int quantity = 1}) {
    if (quantity <= 0) {
      throw ArgumentError.value(quantity, 'quantity', 'must be positive');
    }

    final existing = _lines[item.id];
    if (existing == null) {
      _lines[item.id] = CartLine(item, quantity);
    } else {
      existing.qty += quantity;
    }
    notifyListeners();
  }

  void remove(MenuItem item) {
    final line = _lines[item.id];
    if (line == null) return;
    line.qty -= 1;
    if (line.qty <= 0) _lines.remove(item.id);
    notifyListeners();
  }

  void clear() {
    _lines.clear();
    notifyListeners();
  }

  void syncMenu(Iterable<MenuItem> items) {
    final itemsById = {for (final item in items) item.id: item};
    var changed = false;
    for (final entry in _lines.entries.toList()) {
      final updatedItem = itemsById[entry.key];
      if (updatedItem == null || identical(entry.value.item, updatedItem)) {
        continue;
      }
      _lines[entry.key] = CartLine(updatedItem, entry.value.qty);
      changed = true;
    }
    if (changed) notifyListeners();
  }
}
