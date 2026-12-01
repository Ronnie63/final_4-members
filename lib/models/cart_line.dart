import 'menu_item.dart';

class CartLine {
  final MenuItem item;
  int qty;
  CartLine(this.item, this.qty);

  double get subtotal => (item.effectivePrice * 100).round() * qty / 100;
}
