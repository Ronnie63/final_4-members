import 'package:flutter_application_4/models/menu_item.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('uses the Firebase name field as the displayed item name', () {
    final item = MenuItem.fromMap(
      id: 'item-doc-1',
      data: {'name': 'Iced Tea', 'category': 'Drinks', 'price': 20},
    );

    expect(item.name, 'Iced Tea');
  });

  test('reads common alternate Firebase item field names', () {
    final item = MenuItem.fromMap(
      id: 'iced-tea-1',
      data: {
        'itemName': 'Iced Tea',
        'itemType': 'Beverage',
        'cost': '20.5',
        'isAvailable': true,
        'image': 'https://example.com/tea.png',
      },
    );

    expect(item.name, 'Iced Tea');
    expect(item.category, 'Beverage');
    expect(item.price, 20.5);
    expect(item.available, isTrue);
    expect(item.imageUrl, 'https://example.com/tea.png');
  });

  test(
    'does not use the document ID as the item name when name is missing',
    () {
      final item = MenuItem.fromMap(
        id: 'snack-doc-1',
        data: {'category': 'Snacks', 'price': 35},
      );

      expect(item.name, 'Unnamed item');
      expect(item.category, 'Snacks');
      expect(item.price, 35);
    },
  );

  test('extracts a name from nested or alternate name fields', () {
    final item = MenuItem.fromMap(
      id: 'snack-doc-2',
      data: {
        'name': {'en': 'Spicy Chips'},
        'item_name': 'Fallback name',
      },
    );

    expect(item.name, 'Spicy Chips');
  });

  test('shows the saved percentage discount in the discount description', () {
    final item = MenuItem.fromMap(
      id: 'meal-1',
      data: {
        'name': 'Rice Meal',
        'category': 'Meals',
        'price': 100,
        'discounted_price': 90,
        'discount_type': 'percent',
        'discount_value': 10,
      },
    );

    expect(item.discountDescription, 'Discounted by 10%');
  });
}
