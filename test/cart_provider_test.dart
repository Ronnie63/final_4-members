import 'package:flutter_application_4/models/menu_item.dart';
import 'package:flutter_application_4/providers/cart_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cart quantity and total include discounted unit prices', () {
    const item = MenuItem(
      id: 'meal-1',
      name: 'Chicken Adobo',
      description: '',
      category: 'Meals',
      price: 65,
      discountedPrice: 50,
      available: true,
      imageUrl: '',
      createdAt: null,
      updatedAt: null,
    );
    final cart = CartProvider();

    cart.add(item, quantity: 2);
    expect(cart.count, 2);
    expect(cart.total, 100);

    cart.remove(item);
    expect(cart.count, 1);
    expect(cart.total, 50);
  });

  test('cart rejects non-positive quantities', () {
    const item = MenuItem(
      id: 'meal-1',
      name: 'Chicken Adobo',
      description: '',
      category: 'Meals',
      price: 65,
      available: true,
      imageUrl: '',
      createdAt: null,
      updatedAt: null,
    );

    expect(() => CartProvider().add(item, quantity: 0), throwsArgumentError);
  });

  test('cart total rounds each unit price to currency precision', () {
    const item = MenuItem(
      id: 'fractional-price',
      name: 'Test item',
      description: '',
      category: 'Snacks',
      price: 1.006,
      available: true,
      imageUrl: '',
      createdAt: null,
      updatedAt: null,
    );
    final cart = CartProvider()..add(item, quantity: 2);

    expect(cart.total, 2.02);
  });

  test(
    'cart refresh syncs updated menu item details without losing quantity',
    () {
      const original = MenuItem(
        id: 'meal-1',
        name: 'Chicken Adobo',
        description: '',
        category: 'Meals',
        price: 65,
        available: true,
        imageUrl: '',
        createdAt: null,
        updatedAt: null,
      );
      const updated = MenuItem(
        id: 'meal-1',
        name: 'Chicken Adobo',
        description: '',
        category: 'Meals',
        price: 75,
        available: true,
        imageUrl: '',
        createdAt: null,
        updatedAt: null,
      );
      final cart = CartProvider()..add(original, quantity: 2);

      cart.syncMenu([updated]);

      expect(cart.lines.single.item, same(updated));
      expect(cart.count, 2);
      expect(cart.total, 150);
    },
  );
}
