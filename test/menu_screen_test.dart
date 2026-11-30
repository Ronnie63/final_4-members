import 'package:flutter/material.dart';
import 'package:flutter_application_4/models/menu_item.dart';
import 'package:flutter_application_4/providers/cart_provider.dart';
import 'package:flutter_application_4/providers/menu_provider.dart';
import 'package:flutter_application_4/screens/staff_screens/staff_menu_screen.dart';
import 'package:flutter_application_4/screens/student_screens/menu_screen.dart';
import 'package:flutter_application_4/widgets/organisms/add_ons_dialog.dart';
import 'package:flutter_application_4/widgets/organisms/menu_item_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _MenuProvider extends ChangeNotifier implements MenuProvider {
  _MenuProvider(this.items);

  @override
  List<MenuItem> items;

  @override
  bool loading = false;

  @override
  String? error;

  @override
  Future<void> refresh() async {}

  @override
  Future<void> setAvailability(String id, bool value) async {}

  @override
  Future<void> setDiscountedPrice(String id, double? price) async {}

  @override
  Future<void> saveMenuItem(MenuItemDraft draft) async {}

  @override
  Future<void> deleteMenuItem(String id) async {}
}

MenuItem _item({
  required String id,
  required String name,
  required String category,
  required double price,
}) {
  return MenuItem(
    id: id,
    name: name,
    description: '',
    category: category,
    price: price,
    available: true,
    imageUrl: '',
    createdAt: null,
    updatedAt: null,
  );
}

void main() {
  testWidgets('empty staff menu directs users to Firebase', (tester) async {
    final provider = _MenuProvider([]);
    await tester.pumpWidget(
      ChangeNotifierProvider<MenuProvider>.value(
        value: provider,
        child: const MaterialApp(home: Scaffold(body: StaffMenuScreen())),
      ),
    );

    expect(
      find.text(
        'No menu items found. Add items to the Firebase menu_items collection.',
      ),
      findsOneWidget,
    );
    expect(find.text('Add sample menu'), findsNothing);
  });

  testWidgets('menu separates categories and only meals offer add-ons', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final provider = _MenuProvider([
      _item(id: 'meal', name: 'Rice Meal', category: 'Meals', price: 65),
      _item(id: 'drink', name: 'Iced Tea', category: 'Beverage', price: 20),
      _item(id: 'snack', name: 'Siomai', category: 'Snack foods', price: 35),
    ]);

    await tester.pumpWidget(
      ChangeNotifierProvider<MenuProvider>.value(
        value: provider,
        child: const MaterialApp(home: Scaffold(body: MenuScreen())),
      ),
    );

    expect(find.text('Meals'), findsOneWidget);
    expect(find.text('Beverage'), findsOneWidget);
    expect(find.text('Snack foods'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Meals')).dy,
      lessThan(tester.getTopLeft(find.text('Beverage')).dy),
    );
    final cards = tester.widgetList<MenuItemCard>(find.byType(MenuItemCard));
    expect(cards.length, 3);
    expect(cards.where((card) => card.onAddMore != null).length, 1);
  });

  testWidgets('staff menu search matches item price', (tester) async {
    final provider = _MenuProvider([
      _item(id: 'meal', name: 'Rice Meal', category: 'Meals', price: 65),
      _item(id: 'drink', name: 'Iced Tea', category: 'Drinks', price: 20),
    ]);

    await tester.pumpWidget(
      ChangeNotifierProvider<MenuProvider>.value(
        value: provider,
        child: const MaterialApp(home: Scaffold(body: StaffMenuScreen())),
      ),
    );

    expect(find.byTooltip('Sort'), findsNothing);
    await tester.enterText(find.byType(TextField), '20');
    await tester.pumpAndSettle();
    expect(find.text('Iced Tea'), findsOneWidget);
    expect(find.text('Rice Meal'), findsNothing);
  });

  testWidgets('student menu search filters items by category aliases', (
    tester,
  ) async {
    final provider = _MenuProvider([
      _item(id: 'meal', name: 'Rice Meal', category: 'Meals', price: 65),
      _item(id: 'drink', name: 'Iced Tea', category: 'Beverage', price: 20),
      _item(id: 'snack', name: 'Siomai', category: 'Snack foods', price: 35),
    ]);

    await tester.pumpWidget(
      ChangeNotifierProvider<MenuProvider>.value(
        value: provider,
        child: const MaterialApp(
          home: Scaffold(body: MenuScreen(allowOrdering: false)),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), 'drinks');
    await tester.pumpAndSettle();
    expect(find.text('Iced Tea'), findsOneWidget);
    expect(find.text('Rice Meal'), findsNothing);
    expect(find.text('Siomai'), findsNothing);
  });

  testWidgets('meal card opens add-ons and adds meal plus selected drink', (
    tester,
  ) async {
    final provider = _MenuProvider([
      _item(id: 'meal', name: 'Rice Meal', category: 'Meals', price: 65),
      _item(id: 'drink', name: 'Iced Tea', category: 'Beverage', price: 20),
      _item(id: 'snack', name: 'Siomai', category: 'Snack foods', price: 35),
    ]);
    final cart = CartProvider();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<MenuProvider>.value(value: provider),
          ChangeNotifierProvider<CartProvider>.value(value: cart),
        ],
        child: const MaterialApp(home: Scaffold(body: MenuScreen())),
      ),
    );

    await tester.tap(find.text('Rice Meal'));
    await tester.pumpAndSettle();
    expect(find.byType(AddOnsDialog), findsOneWidget);
    await tester.tap(find.byTooltip('Select Iced Tea'));
    await tester.pump();
    expect(find.text('₱85.00'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(AddOnsDialog),
        matching: find.text('Add to cart'),
      ),
    );
    await tester.pumpAndSettle();

    expect(cart.count, 2);
    expect(cart.total, 85);
  });
}
