import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/cart_line.dart';
import '../models/order_model.dart';
import '../services/firestore_service.dart';

class OrderProvider extends ChangeNotifier {
  OrderProvider.student(this._fs, String uid) : _uid = uid {
    _listen(_fs.ordersForUser(uid));
  }

  OrderProvider.staff(this._fs) : _uid = null {
    _listen(_fs.allOrders());
  }

  final FirestoreService _fs;
  final String? _uid;
  StreamSubscription<List<OrderModel>>? _sub;
  Future<void>? _refreshing;
  Completer<void>? _refreshCompleter;

  List<OrderModel> orders = [];
  bool loading = true;
  String? error;

  void _listen(Stream<List<OrderModel>> stream, {VoidCallback? onFirstEvent}) {
    _sub = stream.listen(
      (data) {
        orders = data;
        loading = false;
        error = null;
        notifyListeners();
        onFirstEvent?.call();
      },
      onError: (e) {
        error = e.toString();
        loading = false;
        notifyListeners();
        onFirstEvent?.call();
      },
    );
  }

  Future<void> refresh() {
    final refreshing = _refreshing;
    if (refreshing != null) return refreshing;

    final attempt = _restartStream();
    _refreshing = attempt;
    return attempt.whenComplete(() {
      if (identical(_refreshing, attempt)) _refreshing = null;
    });
  }

  Future<void> _restartStream() async {
    await _sub?.cancel();
    loading = true;
    error = null;
    notifyListeners();
    final firstEvent = Completer<void>();
    _refreshCompleter = firstEvent;
    _listen(
      _uid == null ? _fs.allOrders() : _fs.ordersForUser(_uid),
      onFirstEvent: () {
        if (!firstEvent.isCompleted) firstEvent.complete();
      },
    );
    await firstEvent.future;
    if (identical(_refreshCompleter, firstEvent)) _refreshCompleter = null;
  }

  Future<double> placeOrder({
    required List<CartLine> lines,
    required double total,
    required String note,
  }) {
    return _fs.placeOrder(
      items: lines
          .map(
            (line) => <String, Object>{
              'itemId': line.item.id,
              'quantity': line.qty,
            },
          )
          .toList(),
      expectedTotal: total,
      pickupNote: note,
    );
  }

  Future<void> advance(OrderModel order) async {
    final next = OrderStatus.next(order.status);
    if (next != null) await _fs.updateStatus(order.id, next);
  }

  Future<void> cancel(OrderModel order) =>
      _fs.updateStatus(order.id, OrderStatus.cancelled);

  Future<void> markPaid(OrderModel order) => _fs.markOrderPaid(order.id);

  Future<OrderCancellationResult> cancelStudentOrder(OrderModel order) {
    final uid = _uid;
    if (uid == null) {
      throw StateError('Only a student can cancel their own order.');
    }
    return _fs.cancelStudentOrder(orderId: order.id, userId: uid);
  }

  @override
  void dispose() {
    if (!(_refreshCompleter?.isCompleted ?? true)) {
      _refreshCompleter!.complete();
    }
    _sub?.cancel();
    super.dispose();
  }
}
