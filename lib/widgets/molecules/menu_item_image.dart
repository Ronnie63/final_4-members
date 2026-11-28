import 'package:flutter/material.dart';

import '../../models/menu_item.dart';

class MenuItemImage extends StatelessWidget {
  const MenuItemImage({
    super.key,
    required this.item,
    required this.width,
    required this.height,
    this.borderRadius = 12,
  });

  final MenuItem item;
  final double width;
  final double height;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: width,
      height: height,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: Icon(
        _categoryIcon(item.category),
        size: 40,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: item.imageUrl.isEmpty
          ? fallback
          : Image.network(
              item.imageUrl,
              width: width,
              height: height,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => fallback,
            ),
    );
  }

  IconData _categoryIcon(String category) {
    switch (category.trim().toLowerCase()) {
      case 'drink':
      case 'drinks':
        return Icons.local_cafe_outlined;
      case 'snack':
      case 'snacks':
        return Icons.bakery_dining_outlined;
      default:
        return Icons.restaurant_outlined;
    }
  }
}
