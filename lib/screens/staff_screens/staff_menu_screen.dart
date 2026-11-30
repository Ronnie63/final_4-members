import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/menu_item.dart';
import '../../providers/menu_provider.dart';
import '../../utils/menu_item_filter.dart';
import '../../widgets/atoms/empty_state.dart';
import '../../widgets/atoms/loading_state.dart';
import '../../widgets/atoms/peso_text.dart';
import '../../widgets/organisms/discount_price_dialog.dart';
import '../../widgets/organisms/menu_item_form_dialog.dart';
import '../../widgets/organisms/refreshable_stream_body.dart';
import '../../widgets/molecules/search_sort_controls.dart';

class StaffMenuScreen extends StatefulWidget {
  const StaffMenuScreen({super.key});

  @override
  State<StaffMenuScreen> createState() => _StaffMenuScreenState();
}

class _StaffMenuScreenState extends State<StaffMenuScreen> {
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

  Future<void> _editItem(
    BuildContext context,
    MenuProvider menu,
    MenuItem item,
  ) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => MenuItemFormDialog(item: item, onSave: menu.saveMenuItem),
    );
    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Menu item updated')));
    }
  }

  Future<void> _deleteItem(
    BuildContext context,
    MenuProvider menu,
    MenuItem item,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove menu item?'),
        content: Text('This will remove ${item.name} from the menu.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await menu.deleteMenuItem(item.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Menu item removed')));
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to remove menu item: $error')),
        );
      }
    }
  }

  Future<void> _setAvailability(
    BuildContext context,
    MenuProvider menu,
    String id,
    bool available,
  ) async {
    try {
      await menu.setAvailability(id, available);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to update availability: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final menu = context.watch<MenuProvider>();
    final visibleItems = MenuItemFilter.filterAndSort(
      menu.items,
      query: _searchController.text,
      sort: _sortOrder,
    );
    return RefreshableStreamBody(
      onRefresh: () async => menu.refresh(),
      builder: (context, controller) {
        if (menu.loading || menu.error != null) {
          final message = menu.loading
              ? LoadingState(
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
          children: [
            SearchSortControls(
              controller: _searchController,
              searchHint: 'Search menu name, category, price...',
              onSearchChanged: (_) => setState(() {}),
              sortValue: _sortOrder.name,
              sortOptions: _sortOptions,
              onSortChanged: (value) => setState(
                () => _sortOrder = MenuItemSort.values.byName(value),
              ),
              showSort: false,
            ),
            if (menu.items.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: EmptyState(
                  'No menu items found. Add items to the Firebase menu_items collection.',
                ),
              )
            else if (visibleItems.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: EmptyState('No menu items match your search.'),
              )
            else
              for (final item in visibleItems)
                _buildMenuItem(context, menu, item),
          ],
        );
      },
    );
  }

  Widget _buildMenuItem(
    BuildContext context,
    MenuProvider menu,
    MenuItem item,
  ) {
    return SwitchListTile(
      secondary: PopupMenuButton<String>(
        tooltip: 'Manage ${item.name}',
        onSelected: (action) {
          switch (action) {
            case 'edit':
              _editItem(context, menu, item);
              break;
            case 'discount':
              showDialog<bool>(
                context: context,
                builder: (_) => DiscountPriceDialog(
                  item: item,
                  onSave: (price) => menu.setDiscountedPrice(item.id, price),
                ),
              ).then((saved) {
                if (saved == true && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Discount updated')),
                  );
                }
              });
              break;
            case 'delete':
              _deleteItem(context, menu, item);
              break;
          }
        },
        itemBuilder: (_) => [
          const PopupMenuItem(value: 'edit', child: Text('Edit item')),
          PopupMenuItem(
            value: 'discount',
            child: Text(item.isDiscounted ? 'Edit discount' : 'Add a discount'),
          ),
          const PopupMenuItem(value: 'delete', child: Text('Remove item')),
        ],
      ),
      title: Text(item.name),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (item.isDiscounted) ...[
                PesoText(
                  item.effectivePrice,
                  style: const TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '₱${item.price.toStringAsFixed(2)}',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
              ] else
                PesoText(item.price),
            ],
          ),
          Text(
            '${item.category} · ${item.available ? 'Available' : 'Sold out'}',
          ),
        ],
      ),
      value: item.available,
      onChanged: (value) => _setAvailability(context, menu, item.id, value),
    );
  }
}
