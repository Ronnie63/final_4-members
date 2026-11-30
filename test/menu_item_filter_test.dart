import 'package:flutter_application_4/models/menu_item.dart';
import 'package:flutter_application_4/utils/menu_item_filter.dart';
import 'package:flutter_test/flutter_test.dart';

MenuItem _item({
  required String id,
  required String name,
  required String category,
  required double price,
  String description = '',
}) {
  return MenuItem(
    id: id,
    name: name,
    description: description,
    category: category,
    price: price,
    available: true,
    imageUrl: '',
    createdAt: null,
    updatedAt: null,
  );
}

void main() {
  final items = [
    _item(
      id: 'meal-1',
      name: 'Chicken Rice',
      category: 'Meals',
      price: 90,
      description: 'Roasted chicken',
    ),
    _item(id: 'drink-1', name: 'Iced Tea', category: 'Beverage', price: 20),
    _item(id: 'snack-1', name: 'Banana Chips', category: 'Snacks', price: 35),
  ];

  test('search matches menu name, category, description, and price', () {
    expect(
      MenuItemFilter.filterAndSort(
        items,
        query: 'roasted',
        sort: MenuItemSort.category,
      ).map((item) => item.id),
      ['meal-1'],
    );
    expect(
      MenuItemFilter.filterAndSort(
        items,
        query: '20',
        sort: MenuItemSort.category,
      ).map((item) => item.id),
      ['drink-1'],
    );
    expect(
      MenuItemFilter.filterAndSort(
        items,
        query: 'drinks',
        sort: MenuItemSort.category,
      ).map((item) => item.id),
      ['drink-1'],
    );
  });

  test('sorts matching search results by ascending and descending price', () {
    expect(
      MenuItemFilter.filterAndSort(
        items,
        query: '',
        sort: MenuItemSort.priceLowToHigh,
      ).map((item) => item.id),
      ['drink-1', 'snack-1', 'meal-1'],
    );
    expect(
      MenuItemFilter.filterAndSort(
        items,
        query: 'chicken',
        sort: MenuItemSort.priceHighToLow,
      ).map((item) => item.id),
      ['meal-1'],
    );
  });
}
