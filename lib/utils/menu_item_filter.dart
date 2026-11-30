import '../models/menu_item.dart';

enum MenuItemSort {
  category,
  nameAscending,
  nameDescending,
  priceLowToHigh,
  priceHighToLow,
}

class MenuItemFilter {
  static List<MenuItem> filterAndSort(
    Iterable<MenuItem> items, {
    required String query,
    required MenuItemSort sort,
  }) {
    final normalizedQuery = query.trim().toLowerCase();
    final result = items.where((item) {
      if (normalizedQuery.isEmpty) return true;
      final searchable = [
        item.name,
        item.category,
        item.description,
        item.id,
        _categoryAliases(item.category),
        item.price.toStringAsFixed(2),
        item.effectivePrice.toStringAsFixed(2),
        '₱${item.price.toStringAsFixed(2)}',
        '₱${item.effectivePrice.toStringAsFixed(2)}',
        item.available ? 'available' : 'sold out',
      ].join(' ').toLowerCase();
      return searchable.contains(normalizedQuery);
    }).toList();

    result.sort((first, second) {
      final comparison = switch (sort) {
        MenuItemSort.category => compareCategories(
          first.category,
          second.category,
        ),
        MenuItemSort.nameAscending => _compareText(
          first.name.toLowerCase(),
          second.name.toLowerCase(),
        ),
        MenuItemSort.nameDescending => _compareText(
          second.name.toLowerCase(),
          first.name.toLowerCase(),
        ),
        MenuItemSort.priceLowToHigh => first.effectivePrice.compareTo(
          second.effectivePrice,
        ),
        MenuItemSort.priceHighToLow => second.effectivePrice.compareTo(
          first.effectivePrice,
        ),
      };
      return comparison != 0
          ? comparison
          : _compareText(first.name.toLowerCase(), second.name.toLowerCase());
    });

    return result;
  }

  static int _compareText(String first, String second) =>
      first.compareTo(second);

  static int compareCategories(String first, String second) {
    final firstRank = _categoryRank(first);
    final secondRank = _categoryRank(second);
    if (firstRank != secondRank) return firstRank.compareTo(secondRank);
    return _compareText(first.toLowerCase(), second.toLowerCase());
  }

  static int _categoryRank(String category) {
    final tokens = category
        .trim()
        .toLowerCase()
        .split(RegExp(r'[^a-z0-9]+'))
        .where((token) => token.isNotEmpty)
        .toSet();
    if (tokens.any(const {'meal', 'meals'}.contains)) return 0;
    if (tokens.any(
      const {'drink', 'drinks', 'beverage', 'beverages'}.contains,
    )) {
      return 1;
    }
    if (tokens.any(const {'snack', 'snacks'}.contains)) return 2;
    return 3;
  }

  static String _categoryAliases(String category) {
    final tokens = category
        .trim()
        .toLowerCase()
        .split(RegExp(r'[^a-z0-9]+'))
        .where((token) => token.isNotEmpty)
        .toSet();
    return [
      if (tokens.any(const {'meal', 'meals'}.contains)) 'meals',
      if (tokens.any(
        const {'drink', 'drinks', 'beverage', 'beverages'}.contains,
      ))
        'drinks beverages',
      if (tokens.any(const {'snack', 'snacks'}.contains)) 'snacks',
    ].join(' ');
  }
}
