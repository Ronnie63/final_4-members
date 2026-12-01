import 'package:cloud_firestore/cloud_firestore.dart';

class PaymentStatus {
  static const pending = 'pending';
  static const paid = 'paid';
}

class OrderStatus {
  static const pending = 'pending';
  static const preparing = 'preparing';
  static const ready = 'ready';
  static const completed = 'completed';
  static const cancelled = 'cancelled';

  static const active = [pending, preparing, ready];
  static const studentCancelable = [pending, preparing];
  static const filters = [
    'all',
    pending,
    preparing,
    ready,
    completed,
    cancelled,
  ];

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

enum OrderCancellationResult {
  cancelled,
  alreadyReady,
  alreadyCompleted,
  noLongerCancelable,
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
  final String userId;
  final String customerName;
  final String customerEmail;
  final String customerPhone;
  final String customerAddress;
  final List<OrderItem> items;
  final double total;
  final String pickupNote;
  final String status;
  final String paymentStatus;
  final String paymentMethod;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const OrderModel({
    required this.id,
    required this.orderNumber,
    this.userId = '',
    required this.customerName,
    this.customerEmail = '',
    this.customerPhone = '',
    this.customerAddress = '',
    required this.items,
    required this.total,
    required this.pickupNote,
    required this.status,
    required this.paymentStatus,
    this.paymentMethod = 'cash_on_pickup',
    required this.createdAt,
    required this.updatedAt,
  });

  String get shortId {
    final number = orderNumber.isEmpty ? id : orderNumber;
    return number.length > 5 ? number.substring(0, 5).toUpperCase() : number;
  }

  OrderModel withStudentProfile(Map<String, dynamic>? profile) => OrderModel(
    id: id,
    orderNumber: orderNumber,
    userId: userId,
    customerName: _profileString(profile, ['fullname', 'name']) ?? customerName,
    customerEmail: _profileValue(profile, 'email') ?? customerEmail,
    customerPhone: _profileValue(profile, 'phone') ?? customerPhone,
    customerAddress: _profileValue(profile, 'address') ?? customerAddress,
    items: items,
    total: total,
    pickupNote: pickupNote,
    status: status,
    paymentStatus: paymentStatus,
    paymentMethod: paymentMethod,
    createdAt: createdAt,
    updatedAt: updatedAt,
  );

  factory OrderModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    return OrderModel(
      id: doc.id,
      orderNumber: d['order_number'] ?? doc.id,
      userId: _profileString(d, ['user_id', 'userId']) ?? '',
      customerName: d['customer_name'] ?? d['userEmail'] ?? '',
      customerEmail:
          _profileString(d, [
            'customer_email',
            'customerEmail',
            'email',
            'userEmail',
          ]) ??
          '',
      customerPhone:
          _profileString(d, ['customer_phone', 'customerPhone', 'phone']) ?? '',
      customerAddress:
          _profileString(d, [
            'customer_address',
            'customerAddress',
            'address',
          ]) ??
          '',
      items: ((d['items'] as List?) ?? [])
          .map((e) => OrderItem.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList(),
      total: (d['total_amount'] ?? d['total'] ?? 0).toDouble(),
      pickupNote: d['pickup_notes'] ?? d['pickupNote'] ?? '',
      status: d['status'] ?? OrderStatus.pending,
      paymentStatus: d['payment_status'] ?? PaymentStatus.pending,
      paymentMethod: d['payment_method'] ?? 'cash_on_pickup',
      createdAt:
          (d['created_at'] as Timestamp?)?.toDate() ??
          (d['createdAt'] as Timestamp?)?.toDate(),
      updatedAt:
          (d['updated_at'] as Timestamp?)?.toDate() ??
          (d['updatedAt'] as Timestamp?)?.toDate(),
    );
  }
}

String? _profileString(Map<String, dynamic>? data, List<String> keys) {
  for (final key in keys) {
    final value = data?[key];
    if (value is String && value.trim().isNotEmpty) return value.trim();
  }
  return null;
}

String? _profileValue(Map<String, dynamic>? data, String key) {
  final value = data?[key];
  return value is String ? value.trim() : null;
}
