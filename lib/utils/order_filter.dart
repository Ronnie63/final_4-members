import '../models/order_model.dart';

class OrderFilter {
  static List<OrderModel> filter({
    required Iterable<OrderModel> orders,
    required String query,
    required String status,
  }) {
    final normalizedQuery = query.trim().toLowerCase();
    return orders.where((order) {
      if (status != 'all' && order.status.toLowerCase() != status) {
        return false;
      }
      if (normalizedQuery.isEmpty) return true;

      final searchable = [
        order.customerName,
        order.id,
        order.orderNumber,
        order.shortId,
        order.status,
        order.pickupNote,
        for (final item in order.items) ...[item.name, item.itemId],
      ].join(' ').toLowerCase();
      return searchable.contains(normalizedQuery);
    }).toList();
  }
}
