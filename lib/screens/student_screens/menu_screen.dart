import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/menu_item.dart';
import '../../providers/cart_provider.dart';
import '../../providers/menu_provider.dart';
import '../../utils/menu_item_filter.dart';
import '../../widgets/atoms/empty_state.dart';
import '../../widgets/atoms/loading_state.dart';
import '../../widgets/organisms/add_ons_dialog.dart';
import '../../widgets/organisms/menu_category_section.dart';
import '../../widgets/organisms/refreshable_stream_body.dart';
import '../../widgets/molecules/search_sort_controls.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key, this.allowOrdering = true});

  final bool allowOrdering;

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  static const _sortOptions = {
    'category': 'Category',
    'nameAscending': 'Name (A to Z)',
    'nameDescending': 'Name (Z to A)',
    'priceLowToHigh': 'Price (Low to High)',
    'priceHighToLow': 'Price (High to Low)',
  };

  final _searchController = TextEditingController();
  MenuItemSort _sortOrder = MenuItemSort.category;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final menu = context.watch<MenuProvider>();
    final visibleItems = MenuItemFilter.filterAndSort(
      menu.items,
      query: _searchController.text,
      sort: _sortOrder,
    );
    final itemsByCategory = <String, List<MenuItem>>{};
    for (final item in visibleItems) {
      final category = item.category.trim().isEmpty ? 'Others' : item.category;
      itemsByCategory.putIfAbsent(category, () => []).add(item);
    }
    final categorySections = itemsByCategory.entries.toList()
      ..sort(
        (first, second) =>
            MenuItemFilter.compareCategories(first.key, second.key),
      );

    Future<bool> openAddOns(MenuItem meal, int quantity) async {
      final addOns = menu.items
          .where(
            (item) =>
                item.available &&
                (_isCategory(item.category, 'drinks') ||
                    _isCategory(item.category, 'snacks')),
          )
          .toList();
      final selection = await showDialog<Map<String, int>>(
        context: context,
        builder: (_) => AddOnsDialog(
          meal: meal,
          mealQuantity: quantity,
          drinks: addOns
              .where((item) => _isCategory(item.category, 'drinks'))
              .toList(),
          snacks: addOns
              .where((item) => _isCategory(item.category, 'snacks'))
              .toList(),
        ),
      );
      if (!context.mounted || selection == null) return false;

      final cart = context.read<CartProvider>();
      cart.add(meal, quantity: quantity);
      final itemsById = {for (final item in addOns) item.id: item};
      for (final entry in selection.entries) {
        final item = itemsById[entry.key];
        if (item != null) cart.add(item, quantity: entry.value);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${meal.name} and add-ons added'),
          duration: const Duration(milliseconds: 800),
        ),
      );
      return true;
    }

    return RefreshableStreamBody(
      onRefresh: () async => menu.refresh(),
      builder: (context, controller) {
        if (menu.loading || menu.error != null) {
          final message = menu.loading
              ? LoadingState(
                  showIndicator: true,
                  message: 'Loading menu...',
                  onRefresh: menu.refresh,
                )
              : EmptyState('Error: ${menu.error}');
          return ListView(
            controller: controller,
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              SizedBox(
                height: MediaQuery.sizeOf(context).height * 0.65,
                child: Center(child: message),
              ),
            ],
          );
        }

        return ListView(
          controller: controller,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            SearchSortControls(
              controller: _searchController,
              searchHint: 'Search meals, snacks, drinks...',
              onSearchChanged: (_) => setState(() {}),
              sortValue: _sortOrder.name,
              sortOptions: _sortOptions,
              onSortChanged: (value) => setState(
                () => _sortOrder = MenuItemSort.values.byName(value),
              ),
            ),
            if (menu.items.isEmpty)
              SizedBox(
                height: MediaQuery.sizeOf(context).height * 0.65,
                child: const EmptyState(
                  'Menu is empty. Ask canteen staff to add items.',
                ),
              )
            else if (visibleItems.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: EmptyState('No menu items match your search.'),
              )
            else if (_sortOrder != MenuItemSort.category)
              _buildSection(
                context,
                '',
                visibleItems,
                openAddOns,
                showHeader: false,
              )
            else ...[
              for (final section in categorySections)
                _buildSection(context, section.key, section.value, openAddOns),
            ],
          ],
        );
      },
    );
  }

  bool _isCategory(String value, String category) {
    final tokens = value
        .trim()
        .toLowerCase()
        .split(RegExp(r'[^a-z0-9]+'))
        .where((token) => token.isNotEmpty)
        .toSet();
    switch (category) {
      case 'drinks':
        return tokens.any(
          const {'drink', 'drinks', 'beverage', 'beverages'}.contains,
        );
      case 'snacks':
        return tokens.any(const {'snack', 'snacks'}.contains);
      case 'meals':
        return tokens.any(const {'meal', 'meals'}.contains);
      default:
        return false;
    }
  }

  Widget _buildSection(
    BuildContext context,
    String title,
    List<MenuItem> items,
    Future<bool> Function(MenuItem, int) openAddOns, {
    bool showHeader = true,
  }) {
    return MenuCategorySection(
      title: title,
      items: items,
      allowOrdering: widget.allowOrdering,
      supportsAddOns: (item) => _isCategory(item.category, 'meals'),
      onAddMore: openAddOns,
      showHeader: showHeader,
      onAdd: (item, quantity) {
        context.read<CartProvider>().add(item, quantity: quantity);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$quantity ${item.name} added'),
            duration: const Duration(milliseconds: 800),
          ),
        );
      },
    );
  }
}
