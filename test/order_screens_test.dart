import 'package:flutter/material.dart';
import 'package:flutter_application_4/models/cart_line.dart';
import 'package:flutter_application_4/models/order_model.dart';
import 'package:flutter_application_4/providers/order_provider.dart';
import 'package:flutter_application_4/screens/staff_screens/staff_orders_screen.dart';
import 'package:flutter_application_4/screens/student_screens/orders_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _OrderProvider extends ChangeNotifier implements OrderProvider {
  _OrderProvider(this.orders);
  int markPaidCalls = 0;

  @override
  List<OrderModel> orders;

  @override
  bool loading = false;

  @override
  String? error;

  @override
  Future<void> refresh() async {}

  @override
  Future<OrderCancellationResult> cancelStudentOrder(OrderModel order) async {
    return switch (order.status) {
      OrderStatus.ready => OrderCancellationResult.alreadyReady,
      OrderStatus.completed => OrderCancellationResult.alreadyCompleted,
      OrderStatus.pending ||
      OrderStatus.preparing => OrderCancellationResult.cancelled,
      _ => OrderCancellationResult.noLongerCancelable,
    };
  }

  @override
  Future<void> advance(OrderModel order) async {}

  @override
  Future<void> cancel(OrderModel order) async {}

  @override
  Future<double> placeOrder({
    required List<CartLine> lines,
    required double total,
    required String note,
  }) async => total;

  @override
  Future<void> markPaid(OrderModel order) async {
    markPaidCalls++;
  }
}

OrderModel _order({
  required String id,
  required String name,
  required String status,
  required DateTime date,
  String email = '',
  String phone = '',
  String address = '',
}) {
  return OrderModel(
    id: id,
    orderNumber: id,
    customerName: name,
    customerEmail: email,
    customerPhone: phone,
    customerAddress: address,
    items: const [],
    total: 25,
    pickupNote: '',
    status: status,
    paymentStatus: 'pending',
    createdAt: date,
    updatedAt: date,
  );
}

Widget _appWithProvider(_OrderProvider provider, Widget screen) {
  return ChangeNotifierProvider<OrderProvider>.value(
    value: provider,
    child: MaterialApp(home: Scaffold(body: screen)),
  );
}

void main() {
  testWidgets('student orders filter by status and report ready-order cancel', (
    tester,
  ) async {
    final provider = _OrderProvider([
      _order(
        id: 'ready-order',
        name: 'Alex Student',
        status: OrderStatus.ready,
        date: DateTime(2026, 1, 2),
      ),
      _order(
        id: 'pending-order',
        name: 'Alex Student',
        status: OrderStatus.pending,
        date: DateTime(2026, 1, 1),
      ),
    ]);

    await tester.pumpWidget(_appWithProvider(provider, const OrdersScreen()));
    expect(find.text('Order #READY'), findsOneWidget);
    expect(find.text('Order #PENDI'), findsOneWidget);
    expect(find.textContaining('Ordered on'), findsNWidgets(2));

    await tester.tap(find.text('Ready'));
    await tester.pumpAndSettle();
    expect(find.text('Order #READY'), findsOneWidget);
    expect(find.text('Order #PENDI'), findsNothing);

    await tester.tap(find.text('Cancel order'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'the food is already ready cannot be cancelled ask the staff for more inquiry',
      ),
      findsOneWidget,
    );
  });

  testWidgets('student can sort by oldest and search orders', (tester) async {
    final provider = _OrderProvider([
      _order(
        id: 'newer-order',
        name: 'Alex Student',
        status: OrderStatus.pending,
        date: DateTime(2026, 1, 2),
      ),
      _order(
        id: 'older-order',
        name: 'Alex Student',
        status: OrderStatus.pending,
        date: DateTime(2026, 1, 1),
      ),
    ]);

    await tester.pumpWidget(_appWithProvider(provider, const OrdersScreen()));
    await tester.tap(find.byTooltip('Sort').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Oldest'));
    await tester.pumpAndSettle();

    final olderOrderY = tester.getTopLeft(find.text('Order #OLDER')).dy;
    final newerOrderY = tester.getTopLeft(find.text('Order #NEWER')).dy;
    expect(olderOrderY, lessThan(newerOrderY));

    await tester.enterText(find.byType(TextField), 'older-order');
    await tester.pumpAndSettle();
    expect(find.text('Order #OLDER'), findsOneWidget);
    expect(find.text('Order #NEWER'), findsNothing);
  });

  testWidgets('staff orders retain history and can sort by order date', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final provider = _OrderProvider([
      _order(
        id: 'completed-order-123',
        name: 'Alex Student',
        status: OrderStatus.completed,
        date: DateTime(2026, 1, 2),
        email: 'alex@example.com',
        phone: '555-0101',
        address: '12 Main Street',
      ),
      _order(
        id: 'cancelled-order-456',
        name: 'Blair Student',
        status: OrderStatus.cancelled,
        date: DateTime(2026, 1, 1),
      ),
    ]);

    await tester.pumpWidget(
      _appWithProvider(provider, const StaffOrdersScreen()),
    );
    expect(find.text('Alex Student'), findsOneWidget);
    expect(find.text('Order ID: COMPL'), findsOneWidget);
    expect(find.text('Email: alex@example.com'), findsOneWidget);
    expect(find.text('Phone: 555-0101'), findsOneWidget);
    expect(find.text('Address: 12 Main Street'), findsOneWidget);
    expect(find.text('Cash on pickup: Unpaid'), findsNWidgets(2));
    expect(find.text('Mark paid'), findsOneWidget);
    expect(find.text('Blair Student'), findsOneWidget);
    expect(find.text('Order ID: CANCE'), findsOneWidget);

    await tester.tap(find.byTooltip('Sort').first);
    await tester.pumpAndSettle();
    expect(find.text('Order ID (A to Z)'), findsNothing);
    await tester.tap(find.text('Oldest date'));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('Blair Student')).dy,
      lessThan(tester.getTopLeft(find.text('Alex Student')).dy),
    );

    await tester.tap(find.text('Mark paid'));
    await tester.pumpAndSettle();
    expect(provider.markPaidCalls, 1);
    expect(find.text('Order marked as paid.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Blair');
    await tester.pumpAndSettle();
    expect(find.text('Blair Student'), findsOneWidget);
    expect(find.text('Alex Student'), findsNothing);
  });

  testWidgets('staff payment actions fit a narrow screen', (tester) async {
    tester.view.physicalSize = const Size(360, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final provider = _OrderProvider([
      _order(
        id: 'ready-order',
        name: 'Alex Student',
        status: OrderStatus.ready,
        date: DateTime(2026, 1, 2),
      ),
    ]);

    await tester.pumpWidget(
      _appWithProvider(provider, const StaffOrdersScreen()),
    );

    expect(find.text('Mark paid'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
