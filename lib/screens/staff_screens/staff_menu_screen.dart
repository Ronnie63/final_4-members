import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/menu_item.dart';
import '../../providers/menu_provider.dart';
import '../../widgets/atoms/empty_state.dart';
import '../../widgets/atoms/loading_state.dart';
import '../../widgets/atoms/peso_text.dart';
import '../../widgets/organisms/discount_price_dialog.dart';
import '../../widgets/organisms/menu_item_form_dialog.dart';
import '../../widgets/organisms/refreshable_stream_body.dart';

class StaffMenuScreen extends StatelessWidget {
  const StaffMenuScreen({super.key});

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
    return RefreshableStreamBody(
      onRefresh: () async => menu.refresh(),
      builder: (context, controller) {
        final Widget? message = menu.loading
            ? LoadingState(onRefresh: menu.refresh)
            : menu.error != null
            ? EmptyState('Error: ${menu.error}')
            : menu.items.isEmpty
            ? const EmptyState(
                'No menu items found. Add items to the Firebase menu_items collection.',
              )
            : null;

        if (message != null) {
          return ListView(
            controller: controller,
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              SizedBox(
                height: MediaQuery.sizeOf(context).height * 0.65,
                child: message,
              ),
            ],
          );
        }

        return ListView(
          controller: controller,
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            for (final item in menu.items)
              SwitchListTile(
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
                            onSave: (price) =>
                                menu.setDiscountedPrice(item.id, price),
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
                    const PopupMenuItem(
                      value: 'edit',
                      child: Text('Edit item'),
                    ),
                    PopupMenuItem(
                      value: 'discount',
                      child: Text(
                        item.isDiscounted ? 'Edit discount' : 'Add a discount',
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text('Remove item'),
                    ),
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
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                        ] else
                          PesoText(item.price),
                      ],
                    ),
                    Text(item.available ? 'Available' : 'Sold out'),
                  ],
                ),
                value: item.available,
                onChanged: (value) =>
                    _setAvailability(context, menu, item.id, value),
              ),
          ],
        );
      },
    );
  }
}
