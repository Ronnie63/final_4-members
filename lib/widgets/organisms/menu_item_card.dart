import 'package:flutter/material.dart';

import '../../models/menu_item.dart';
import '../atoms/peso_text.dart';
import '../molecules/menu_item_image.dart';

class MenuItemCard extends StatefulWidget {
  const MenuItemCard({
    super.key,
    required this.item,
    this.allowOrdering = true,
    this.onAdd,
    this.onAddMore,
  });

  final MenuItem item;
  final bool allowOrdering;
  final ValueChanged<int>? onAdd;
  final Future<bool> Function(int quantity)? onAddMore;

  @override
  State<MenuItemCard> createState() => _MenuItemCardState();
}

class _MenuItemCardState extends State<MenuItemCard> {
  int _quantity = 1;

  bool get _isMeal {
    final category = widget.item.category.trim().toLowerCase();
    return category == 'meal' || category == 'meals';
  }

  Future<void> _openAddOns() async {
    final onAddMore = widget.onAddMore;
    if (onAddMore == null) return;
    final added = await onAddMore(_quantity > 0 ? _quantity : 1);
    if (added && mounted) setState(() => _quantity = 1);
  }

  void _addToCart() {
    final onAdd = widget.onAdd;
    if (onAdd == null || _quantity == 0) return;
    onAdd(_quantity);
    setState(() => _quantity = 1);
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final canOrder = widget.allowOrdering && item.available;
    final status = !item.available
        ? 'Sold out'
        : item.isDiscounted
        ? item.discountDescription
        : null;

    return LayoutBuilder(
      builder: (context, constraints) {
        final imageWidth = constraints.maxWidth < 380 ? 104.0 : 132.0;
        return Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: canOrder && _isMeal && widget.onAddMore != null
                ? _openAddOns
                : null,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  MenuItemImage(item: item, width: imageWidth, height: 164),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                item.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w900),
                              ),
                            ),
                            if (status != null) ...[
                              const SizedBox(width: 6),
                              ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 160,
                                ),
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: Colors.red,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 4,
                                    ),
                                    child: Text(
                                      status,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(child: _price(context, item)),
                            if (widget.allowOrdering) _quantityControl(item),
                          ],
                        ),
                        if (widget.allowOrdering) ...[
                          const SizedBox(height: 8),
                          if (_isMeal && widget.onAddMore != null) ...[
                            OutlinedButton.icon(
                              onPressed: canOrder ? _openAddOns : null,
                              icon: const Icon(Icons.add),
                              label: const Text('Add more'),
                            ),
                            const SizedBox(height: 6),
                          ],
                          FilledButton.icon(
                            onPressed: canOrder && _quantity > 0
                                ? _addToCart
                                : null,
                            icon: const Icon(Icons.add_shopping_cart),
                            label: const Text('Add to cart'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _price(BuildContext context, MenuItem item) {
    if (!item.isDiscounted) return PesoText(item.price);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        PesoText(
          item.effectivePrice,
          style: const TextStyle(
            color: Colors.green,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          '₱${item.price.toStringAsFixed(2)}',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            decoration: TextDecoration.lineThrough,
          ),
        ),
      ],
    );
  }

  Widget _quantityControl(MenuItem item) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Remove one ${item.name}',
          visualDensity: VisualDensity.compact,
          constraints: const BoxConstraints.tightFor(width: 36, height: 36),
          onPressed: widget.item.available && _quantity > 0
              ? () => setState(() => _quantity -= 1)
              : null,
          icon: const Icon(Icons.remove),
        ),
        SizedBox(
          width: 24,
          child: Text('$_quantity', textAlign: TextAlign.center),
        ),
        IconButton(
          tooltip: 'Add one ${item.name}',
          visualDensity: VisualDensity.compact,
          constraints: const BoxConstraints.tightFor(width: 36, height: 36),
          onPressed: widget.item.available
              ? () => setState(() => _quantity += 1)
              : null,
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }
}
