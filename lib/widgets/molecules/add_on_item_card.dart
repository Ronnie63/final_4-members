import 'package:flutter/material.dart';

import '../../models/menu_item.dart';
import '../atoms/peso_text.dart';
import 'menu_item_image.dart';

class AddOnItemCard extends StatelessWidget {
  const AddOnItemCard({
    super.key,
    required this.item,
    required this.quantity,
    required this.onIncrement,
    required this.onDecrement,
  });

  final MenuItem item;
  final int quantity;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;

  @override
  Widget build(BuildContext context) {
    final priceStyle = TextStyle(
      color: item.isDiscounted ? Colors.green : null,
      fontWeight: FontWeight.w600,
    );

    return SizedBox(
      width: 128,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Tooltip(
            message: 'Select ${item.name}',
            child: InkWell(
              onTap: quantity == 0 ? onIncrement : null,
              borderRadius: BorderRadius.circular(12),
              child: MenuItemImage(
                item: item,
                width: 108,
                height: 76,
                borderRadius: 12,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            item.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (item.isDiscounted) ...[
            PesoText(item.effectivePrice, style: priceStyle),
            Text(
              '₱${item.price.toStringAsFixed(2)}',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                decoration: TextDecoration.lineThrough,
              ),
            ),
            Text(
              item.discountDescription!,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: Colors.green, fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
            ),
          ] else
            PesoText(item.effectivePrice, style: priceStyle),
          if (quantity > 0)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: 'Remove one ${item.name}',
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints.tightFor(
                    width: 32,
                    height: 32,
                  ),
                  onPressed: onDecrement,
                  icon: const Icon(Icons.remove, size: 18),
                ),
                Text('$quantity'),
                IconButton(
                  tooltip: 'Add one ${item.name}',
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints.tightFor(
                    width: 32,
                    height: 32,
                  ),
                  onPressed: onIncrement,
                  icon: const Icon(Icons.add, size: 18),
                ),
              ],
            )
          else
            const SizedBox(height: 32),
        ],
      ),
    );
  }
}
