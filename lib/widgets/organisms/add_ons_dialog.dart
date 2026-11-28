import 'package:flutter/material.dart';

import '../../models/menu_item.dart';
import '../atoms/peso_text.dart';
import '../molecules/add_on_item_card.dart';
import '../molecules/menu_item_image.dart';

class AddOnsDialog extends StatefulWidget {
  const AddOnsDialog({
    super.key,
    required this.meal,
    required this.mealQuantity,
    required this.drinks,
    required this.snacks,
  });

  final MenuItem meal;
  final int mealQuantity;
  final List<MenuItem> drinks;
  final List<MenuItem> snacks;

  @override
  State<AddOnsDialog> createState() => _AddOnsDialogState();
}

class _AddOnsDialogState extends State<AddOnsDialog> {
  final Map<String, int> _quantities = {};

  double get _total {
    var total = widget.meal.effectivePrice * widget.mealQuantity;
    for (final item in [...widget.drinks, ...widget.snacks]) {
      total += item.effectivePrice * (_quantities[item.id] ?? 0);
    }
    return total;
  }

  void _changeQuantity(MenuItem item, int change) {
    setState(() {
      final next = (_quantities[item.id] ?? 0) + change;
      if (next <= 0) {
        _quantities.remove(item.id);
      } else {
        _quantities[item.id] = next;
      }
    });
  }

  void _addToCart() {
    Navigator.of(context).pop(Map<String, int>.unmodifiable(_quantities));
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.sizeOf(context);
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: SizedBox(
        width: 520,
        height: media.height * 0.88,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Stack(
                      children: [
                        MenuItemImage(
                          item: widget.meal,
                          width: double.infinity,
                          height: 156,
                          borderRadius: 22,
                        ),
                        Positioned(
                          top: 4,
                          right: 4,
                          child: Material(
                            color: Theme.of(context).colorScheme.surface,
                            shape: const CircleBorder(),
                            child: IconButton(
                              tooltip: 'Close add-ons',
                              onPressed: () => Navigator.of(context).pop(),
                              icon: const Icon(Icons.close),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      widget.meal.name,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                    const SizedBox(height: 12),
                    _buildSection('Drinks', widget.drinks),
                    const SizedBox(height: 8),
                    _buildSection('Snacks', widget.snacks),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total amount',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      PesoText(
                        _total,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: _addToCart,
                    child: const Text('Add to cart'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, List<MenuItem> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text('No ${title.toLowerCase()} available'),
          )
        else
          SizedBox(
            height: 180,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(width: 4),
              itemBuilder: (context, index) {
                final item = items[index];
                return AddOnItemCard(
                  item: item,
                  quantity: _quantities[item.id] ?? 0,
                  onIncrement: () => _changeQuantity(item, 1),
                  onDecrement: () => _changeQuantity(item, -1),
                );
              },
            ),
          ),
      ],
    );
  }
}
