import 'package:cloud_firestore/cloud_firestore.dart';

class OrderStatus {
  static const pending = 'pending';
  static const preparing = 'preparing';
  static const ready = 'ready';
  static const completed = 'completed';
  static const cancelled = 'cancelled';

  static const active = [pending, preparing, ready];

  static String? next(String current) {
    switch (current) {
      case pending:
        return preparing;
      case preparing:
        return ready;
      case ready:
        return completed;
      default:
        return null;
    }
  }
}

class OrderItem {
  final String itemId;
  final String name;
  final double price;
  final int qty;

  const OrderItem({
    required this.itemId,
    required this.name,
    required this.price,
    required this.qty,
  });

  factory OrderItem.fromMap(Map<String, dynamic> m) => OrderItem(
    itemId: m['item_id'] ?? m['itemId'] ?? '',
    name: m['name'] ?? '',
    price: (m['price'] ?? 0).toDouble(),
    qty: ((m['quantity'] ?? m['qty'] ?? 1) as num).toInt(),
  );

  Map<String, dynamic> toMap() => {
    'item_id': itemId,
    'name': name,
    'price': price,
    'quantity': qty,
  };
}

class OrderModel {
  final String id;
  final String orderNumber;
  final String customerName;
  final List<OrderItem> items;
  final double total;
  final String pickupNote;
  final String status;
  final String paymentStatus;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const OrderModel({
    required this.id,
    required this.orderNumber,
    required this.customerName,
    required this.items,
    required this.total,
    required this.pickupNote,
    required this.status,
    required this.paymentStatus,
    required this.createdAt,
    required this.updatedAt,
  });

  String get shortId {
    final number = orderNumber.isEmpty ? id : orderNumber;
    return number.length > 5 ? number.substring(0, 5).toUpperCase() : number;
  }

  factory OrderModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    return OrderModel(
      id: doc.id,
      orderNumber: d['order_number'] ?? doc.id,
      customerName: d['customer_name'] ?? d['userEmail'] ?? '',
      items: ((d['items'] as List?) ?? [])
          .map((e) => OrderItem.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList(),
      total: (d['total_amount'] ?? d['total'] ?? 0).toDouble(),
      pickupNote: d['pickup_notes'] ?? d['pickupNote'] ?? '',
      status: d['status'] ?? OrderStatus.pending,
      paymentStatus: d['payment_status'] ?? 'pending',
      createdAt:
          (d['created_at'] as Timestamp?)?.toDate() ??
          (d['createdAt'] as Timestamp?)?.toDate(),
      updatedAt:
          (d['updated_at'] as Timestamp?)?.toDate() ??
          (d['updatedAt'] as Timestamp?)?.toDate(),
    );
  }
}
