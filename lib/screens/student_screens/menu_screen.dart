import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/menu_item.dart';
import '../../providers/cart_provider.dart';
import '../../providers/menu_provider.dart';
import '../../widgets/atoms/empty_state.dart';
import '../../widgets/atoms/loading_state.dart';
import '../../widgets/organisms/add_ons_dialog.dart';
import '../../widgets/organisms/menu_item_card.dart';

class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key, this.allowOrdering = true});

  final bool allowOrdering;

  @override
  Widget build(BuildContext context) {
    final menu = context.watch<MenuProvider>();
    if (menu.loading) {
      return Center(
        child: LoadingState(
          showIndicator: false,
          message: 'Loading menu...',
          onRefresh: menu.refresh,
        ),
      );
    }
    if (menu.error != null) return EmptyState('Error: ${menu.error}');
    if (menu.items.isEmpty) {
      return const EmptyState('Menu is empty. Ask canteen staff to add items.');
    }

    final meals = _inCategory(menu.items, 'meals');
    final drinks = _inCategory(menu.items, 'drinks');
    final snacks = _inCategory(menu.items, 'snacks');
    final otherItems = menu.items
        .where(
          (item) =>
              !_isCategory(item.category, 'meals') &&
              !_isCategory(item.category, 'drinks') &&
              !_isCategory(item.category, 'snacks'),
        )
        .toList();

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

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        _buildSection(context, 'Meals', meals, allowOrdering, openAddOns),
        _buildSection(context, 'Drinks', drinks, allowOrdering, openAddOns),
        _buildSection(context, 'Snacks', snacks, allowOrdering, openAddOns),
        if (otherItems.isNotEmpty)
          _buildSection(
            context,
            'Other items',
            otherItems,
            allowOrdering,
            openAddOns,
          ),
      ],
    );
  }

  List<MenuItem> _inCategory(List<MenuItem> items, String category) => items
      .where((item) => _isCategory(item.category, category))
      .toList();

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
    bool canOrder,
    Future<bool> Function(MenuItem, int) openAddOns,
  ) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
        ),
        for (final item in items)
          MenuItemCard(
            key: ValueKey(item.id),
            item: item,
            allowOrdering: canOrder,
            onAdd: canOrder
                ? (quantity) {
                    context.read<CartProvider>().add(
                      item,
                      quantity: quantity,
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('$quantity ${item.name} added'),
                        duration: const Duration(milliseconds: 800),
                      ),
                    );
                  }
                : null,
            onAddMore: canOrder && _isCategory(item.category, 'meals')
                ? (quantity) => openAddOns(item, quantity)
                : null,
          ),
      ],
    );
  }
}
