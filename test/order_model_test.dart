import 'package:flutter_application_4/models/order_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('OrderItem Firestore data', () {
    test('writes the revised item snapshot fields', () {
      const item = OrderItem(
        itemId: 'menu-123',
        name: 'Chicken Adobo',
        price: 65,
        qty: 2,
      );

      expect(item.toMap(), {
        'item_id': 'menu-123',
        'name': 'Chicken Adobo',
        'price': 65,
        'quantity': 2,
      });
    });

    test('reads existing item snapshots', () {
      final item = OrderItem.fromMap({
        'itemId': 'menu-123',
        'name': 'Chicken Adobo',
        'price': 65,
        'qty': 2,
      });

      expect(item.itemId, 'menu-123');
      expect(item.name, 'Chicken Adobo');
      expect(item.price, 65);
      expect(item.qty, 2);
    });
  });
}
