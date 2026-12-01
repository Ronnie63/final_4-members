import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/menu_item.dart';
import '../models/order_model.dart';
import 'image_upload_service.dart';
import 'order_worker_service.dart';

class FirestoreService {
  final _db = FirebaseFirestore.instance;

  Stream<List<MenuItem>> menuStream() =>
      _db.collection('menu_items').snapshots().map((snapshot) {
        final items = snapshot.docs.map(MenuItem.fromDoc).toList()
          ..sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
          );
        return items;
      });

  Future<void> setAvailability(String id, bool available) =>
      _db.collection('menu_items').doc(id).update({
        'is_available': available,
        'updated_at': FieldValue.serverTimestamp(),
      });

  Future<void> setDiscountedPrice(String id, double? price) =>
      _db.collection('menu_items').doc(id).update({
        'discounted_price': price ?? FieldValue.delete(),
        'discount_type': FieldValue.delete(),
        'discount_value': FieldValue.delete(),
        'updated_at': FieldValue.serverTimestamp(),
      });

  Future<void> saveMenuItem(MenuItemDraft draft) async {
    final collection = _db.collection('menu_items');
    final document = draft.id == null
        ? collection.doc()
        : collection.doc(draft.id);
    var imageUrl = draft.imageUrl.trim();

    if (draft.imageData != null) {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw StateError('Sign in before uploading a menu image.');
      }
      final idToken = await user.getIdToken();
      if (idToken == null || idToken.isEmpty) {
        throw StateError('Could not get a Firebase sign-in token.');
      }
      final contentType = draft.imageContentType ?? 'image/jpeg';
      imageUrl = await ImageUploadService.instance.upload(
        purpose: ImageUploadPurpose.menu,
        bytes: draft.imageData!,
        contentType: contentType,
        fileName: 'menu-${document.id}',
        idToken: idToken,
      );
    }

    final data = <String, Object?>{
      'name': draft.name,
      'description': draft.description,
      'category': draft.category,
      'price': draft.price,
      'image_url': imageUrl,
      'is_available': draft.available,
      'updated_at': FieldValue.serverTimestamp(),
    };
    if (draft.discountedPrice != null) {
      data['discounted_price'] = draft.discountedPrice;
      data['discount_type'] = draft.discountType ?? 'amount';
      data['discount_value'] =
          draft.discountValue ?? draft.price - draft.discountedPrice!;
    } else if (draft.id != null) {
      data['discounted_price'] = FieldValue.delete();
      data['discount_type'] = FieldValue.delete();
      data['discount_value'] = FieldValue.delete();
    }

    if (draft.id == null) {
      data['created_at'] = FieldValue.serverTimestamp();
      await document.set(data);
    } else {
      await document.update(data);
    }
  }

  Future<void> deleteMenuItem(String id) =>
      _db.collection('menu_items').doc(id).delete();

  Future<double> placeOrder({
    required List<Map<String, Object>> items,
    required double expectedTotal,
    required String pickupNote,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw StateError('Sign in before placing an order.');
    }
    final idToken = await user.getIdToken();
    if (idToken == null || idToken.isEmpty) {
      throw StateError('Could not get a Firebase sign-in token.');
    }
    return OrderWorkerService.instance.placeOrder(
      idToken: idToken,
      items: items,
      expectedTotal: expectedTotal,
      pickupNote: pickupNote,
    );
  }

  Stream<List<OrderModel>> ordersForUser(String uid) {
    final controller = StreamController<List<OrderModel>>();
    var currentOrders = <OrderModel>[];
    var legacyOrders = <OrderModel>[];
    var currentReady = false;
    var legacyReady = false;

    void emitOrders() {
      if (!currentReady || !legacyReady) return;
      final byId = <String, OrderModel>{
        for (final order in legacyOrders) order.id: order,
        for (final order in currentOrders) order.id: order,
      };
      controller.add(_sortNewest(byId.values.toList()));
    }

    final currentSubscription = _db
        .collection('orders')
        .where('user_id', isEqualTo: uid)
        .snapshots()
        .listen((snapshot) {
          currentOrders = snapshot.docs.map(OrderModel.fromDoc).toList();
          currentReady = true;
          emitOrders();
        }, onError: controller.addError);
    final legacySubscription = _db
        .collection('orders')
        .where('userId', isEqualTo: uid)
        .snapshots()
        .listen((snapshot) {
          legacyOrders = snapshot.docs.map(OrderModel.fromDoc).toList();
          legacyReady = true;
          emitOrders();
        }, onError: controller.addError);

    controller.onCancel = () async {
      await currentSubscription.cancel();
      await legacySubscription.cancel();
    };
    return controller.stream;
  }

  Stream<List<OrderModel>> activeOrders() => _db
      .collection('orders')
      .where('status', whereIn: OrderStatus.active)
      .snapshots()
      .map((s) => _sortNewest(s.docs.map(OrderModel.fromDoc).toList()));

  Stream<List<OrderModel>> allOrders() {
    final profileCache = <String, Future<Map<String, dynamic>?>>{};
    return _db.collection('orders').snapshots().asyncMap((snapshot) async {
      final orders = snapshot.docs.map(OrderModel.fromDoc).toList();
      final profiles = <String, Map<String, dynamic>?>{};
      await Future.wait(
        orders.map((order) async {
          if (order.userId.isEmpty) return;
          final profile = await profileCache.putIfAbsent(
            order.userId,
            () => _db
                .collection('users')
                .doc(order.userId)
                .get()
                .then((document) => document.data()),
          );
          profiles[order.userId] = profile;
        }),
      );
      return _sortNewest(
        orders
            .map((order) => order.withStudentProfile(profiles[order.userId]))
            .toList(),
      );
    });
  }

  Future<void> updateStatus(String orderId, String status) => _db
      .collection('orders')
      .doc(orderId)
      .update({'status': status, 'updated_at': FieldValue.serverTimestamp()});

  Future<void> markOrderPaid(String orderId) => _db
      .collection('orders')
      .doc(orderId)
      .update({
        'payment_status': 'paid',
        'updated_at': FieldValue.serverTimestamp(),
      });

  Future<OrderCancellationResult> cancelStudentOrder({
    required String orderId,
    required String userId,
  }) {
    final order = _db.collection('orders').doc(orderId);
    return _db.runTransaction((transaction) async {
      final snapshot = await transaction.get(order);
      if (!snapshot.exists) {
        throw StateError('This order no longer exists.');
      }

      final data = snapshot.data()!;
      final ownerId = data['user_id'] ?? data['userId'];
      if (ownerId != userId) {
        throw StateError(
          'This order does not belong to the signed-in student.',
        );
      }

      final status = data['status'] as String? ?? OrderStatus.pending;
      if (status == OrderStatus.ready) {
        return OrderCancellationResult.alreadyReady;
      }
      if (status == OrderStatus.completed) {
        return OrderCancellationResult.alreadyCompleted;
      }
      if (!OrderStatus.studentCancelable.contains(status)) {
        return OrderCancellationResult.noLongerCancelable;
      }

      transaction.update(order, {
        'status': OrderStatus.cancelled,
        'updated_at': FieldValue.serverTimestamp(),
      });
      return OrderCancellationResult.cancelled;
    });
  }

  List<OrderModel> _sortNewest(List<OrderModel> list) {
    final now = DateTime.now();
    list.sort((a, b) => (b.createdAt ?? now).compareTo(a.createdAt ?? now));
    return list;
  }
}
