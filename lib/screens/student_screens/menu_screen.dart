import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/menu_item.dart';
import '../../providers/cart_provider.dart';
import '../../providers/menu_provider.dart';
import '../../widgets/atoms/empty_state.dart';
import '../../widgets/atoms/loading_state.dart';
import '../../widgets/organisms/add_ons_dialog.dart';
import '../../widgets/organisms/menu_category_section.dart';
import '../../widgets/organisms/refreshable_stream_body.dart';

class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key, this.allowOrdering = true});

  final bool allowOrdering;

  @override
  Widget build(BuildContext context) {
    final menu = context.watch<MenuProvider>();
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

    return RefreshableStreamBody(
      onRefresh: () async => menu.refresh(),
      builder: (context, controller) {
        final Widget? message = menu.loading
            ? LoadingState(
                showIndicator: false,
                message: 'Loading menu...',
                onRefresh: menu.refresh,
              )
            : menu.error != null
            ? EmptyState('Error: ${menu.error}')
            : menu.items.isEmpty
            ? const EmptyState('Menu is empty. Ask canteen staff to add items.')
            : null;

        return ListView(
          controller: controller,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            if (message != null)
              SizedBox(
                height: MediaQuery.sizeOf(context).height * 0.65,
                child: message,
              )
            else ...[
              _buildSection(context, 'Meals', meals, openAddOns),
              _buildSection(context, 'Drinks', drinks, openAddOns),
              _buildSection(context, 'Snacks', snacks, openAddOns),
              if (otherItems.isNotEmpty)
                _buildSection(context, 'Other items', otherItems, openAddOns),
            ],
          ],
        );
      },
    );
  }

  List<MenuItem> _inCategory(List<MenuItem> items, String category) =>
      items.where((item) => _isCategory(item.category, category)).toList();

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
    Future<bool> Function(MenuItem, int) openAddOns,
  ) {
    return MenuCategorySection(
      title: title,
      items: items,
      allowOrdering: allowOrdering,
      supportsAddOns: (item) => _isCategory(item.category, 'meals'),
      onAddMore: openAddOns,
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
