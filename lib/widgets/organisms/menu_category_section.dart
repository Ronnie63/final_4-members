import 'package:flutter/material.dart';

import '../../models/menu_item.dart';
import 'menu_item_card.dart';

class MenuCategorySection extends StatelessWidget {
  const MenuCategorySection({
    required this.title,
    required this.items,
    required this.allowOrdering,
    required this.onAdd,
    required this.supportsAddOns,
    required this.onAddMore,
    this.showHeader = true,
    super.key,
  });

  final String title;
  final List<MenuItem> items;
  final bool allowOrdering;
  final void Function(MenuItem item, int quantity) onAdd;
  final bool Function(MenuItem item) supportsAddOns;
  final Future<bool> Function(MenuItem item, int quantity) onAddMore;
  final bool showHeader;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showHeader)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
        for (final item in items)
          MenuItemCard(
            key: ValueKey(item.id),
            item: item,
            allowOrdering: allowOrdering,
            onAdd: allowOrdering ? (quantity) => onAdd(item, quantity) : null,
            onAddMore: allowOrdering && supportsAddOns(item)
                ? (quantity) => onAddMore(item, quantity)
                : null,
          ),
      ],
    );
  }
}
