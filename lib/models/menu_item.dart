import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

class MenuItem {
  final String id;
  final String name;
  final String description;
  final String category;
  final double price;
  final double? discountedPrice;
  final String? discountType;
  final double? discountValue;
  final bool available;
  final String imageUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const MenuItem({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.price,
    this.discountedPrice,
    this.discountType,
    this.discountValue,
    required this.available,
    required this.imageUrl,
    required this.createdAt,
    required this.updatedAt,
  });

  double get effectivePrice =>
      discountedPrice != null &&
          discountedPrice! > 0 &&
          discountedPrice! < price
      ? discountedPrice!
      : price;

  bool get isDiscounted => effectivePrice < price;

  String? get discountDescription {
    if (!isDiscounted) return null;
    if (discountType == 'percent' && discountValue != null) {
      return 'Discounted by ${_formatDiscountValue(discountValue!)}%';
    }
    final amount = discountValue ?? price - effectivePrice;
    return 'Discounted by ₱${amount.toStringAsFixed(2)}';
  }

  factory MenuItem.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    return MenuItem.fromMap(id: doc.id, data: doc.data()!);
  }

  factory MenuItem.fromMap({
    required String id,
    required Map<String, dynamic> data,
  }) {
    final rawDiscount = data['discounted_price'] ?? data['discountedPrice'];
    final rawCategory =
        data['category'] ??
        data['item_category'] ??
        data['itemCategory'] ??
        data['item_type'] ??
        data['itemType'] ??
        data['type'];
    final rawPrice = data['price'] ?? data['amount'] ?? data['cost'];
    final rawAvailability =
        data['is_available'] ?? data['isAvailable'] ?? data['available'];
    final rawImage =
        data['image_url'] ?? data['imageUrl'] ?? data['image'] ?? '';

    return MenuItem(
      id: id,
      name:
          _firstString([
            data['name'],
            data['item_name'],
            data['itemName'],
            data['food_name'],
            data['foodName'],
            data['product_name'],
            data['productName'],
            data['menu_name'],
            data['menuName'],
            data['title'],
          ]) ??
          'Unnamed item',
      description: _firstString([data['description']]) ?? '',
      category: _firstString([rawCategory]) ?? 'Others',
      price: _parsePrice(rawPrice),
      discountedPrice: rawDiscount is num ? rawDiscount.toDouble() : null,
      discountType: (data['discount_type'] ?? data['discountType']) as String?,
      discountValue: (data['discount_value'] ?? data['discountValue']) is num
          ? ((data['discount_value'] ?? data['discountValue']) as num)
                .toDouble()
          : null,
      available: rawAvailability is bool ? rawAvailability : true,
      imageUrl: _firstString([rawImage]) ?? '',
      createdAt:
          _parseDate(data['created_at']) ?? _parseDate(data['createdAt']),
      updatedAt:
          _parseDate(data['updated_at']) ?? _parseDate(data['updatedAt']),
    );
  }
}

class MenuItemDraft {
  const MenuItemDraft({
    this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.price,
    required this.discountedPrice,
    this.discountType,
    this.discountValue,
    required this.available,
    required this.imageUrl,
    this.imageData,
    this.imageContentType,
  });

  final String? id;
  final String name;
  final String description;
  final String category;
  final double price;
  final double? discountedPrice;
  final String? discountType;
  final double? discountValue;
  final bool available;
  final String imageUrl;
  final Uint8List? imageData;
  final String? imageContentType;
}

String _formatDiscountValue(double value) {
  if (value == value.roundToDouble()) return value.toInt().toString();
  return value
      .toStringAsFixed(2)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
}

String? _firstString(List<Object?> values) {
  for (final value in values) {
    if (value is String && value.trim().isNotEmpty) return value.trim();
    if (value is Map) {
      for (final key in const [
        'name',
        'title',
        'value',
        'text',
        'en',
        'english',
      ]) {
        final nested = _firstString([value[key]]);
        if (nested != null) return nested;
      }
      final nested = _firstString(value.values.toList());
      if (nested != null) return nested;
    }
    if (value is Iterable) {
      final nested = _firstString(value.toList());
      if (nested != null) return nested;
    }
  }
  return null;
}

double _parsePrice(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim()) ?? 0;
  return 0;
}

DateTime? _parseDate(Object? value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  return null;
}
