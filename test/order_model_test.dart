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

  test('order can be enriched with current student profile details', () {
    const order = OrderModel(
      id: 'order-1',
      orderNumber: 'order-1',
      userId: 'student-1',
      customerName: 'Old Name',
      items: [],
      total: 25,
      pickupNote: '',
      status: OrderStatus.pending,
      paymentStatus: 'pending',
      createdAt: null,
      updatedAt: null,
    );

    final enriched = order.withStudentProfile({
      'fullname': 'Taylor Student',
      'email': 'taylor@example.com',
      'phone': '555-0101',
      'address': '12 Main Street',
    });

    expect(enriched.customerName, 'Taylor Student');
    expect(enriched.customerEmail, 'taylor@example.com');
    expect(enriched.customerPhone, '555-0101');
    expect(enriched.customerAddress, '12 Main Street');
  });
}
