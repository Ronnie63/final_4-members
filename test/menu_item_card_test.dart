import 'package:flutter/material.dart';
import 'package:flutter_application_4/models/menu_item.dart';
import 'package:flutter_application_4/widgets/organisms/menu_item_card.dart';
import 'package:flutter_test/flutter_test.dart';

MenuItem testItem({
  String id = 'meal-1',
  String category = 'Meals',
  double price = 65,
  double? discountedPrice,
  bool available = true,
}) {
  return MenuItem(
    id: id,
    name: 'Chicken Adobo',
    description: '',
    category: category,
    price: price,
    discountedPrice: discountedPrice,
    available: available,
    imageUrl: '',
    createdAt: null,
    updatedAt: null,
  );
}

void main() {
  testWidgets(
    'menu card starts at one and resets to one after adding selected qty',
    (tester) async {
      int? addedQuantity;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MenuItemCard(
              item: testItem(),
              onAdd: (quantity) => addedQuantity = quantity,
            ),
          ),
        ),
      );

      expect(
        tester.widget<Text>(find.text('Chicken Adobo')).style?.fontWeight,
        FontWeight.w900,
      );
      expect(find.text('Sold out'), findsNothing);
      expect(find.text('Discounted'), findsNothing);
      expect(find.text('1'), findsOneWidget);

      await tester.tap(find.byTooltip('Add one Chicken Adobo'));
      await tester.pump();
      await tester.tap(find.byTooltip('Add one Chicken Adobo'));
      await tester.pump();
      await tester.tap(find.byTooltip('Remove one Chicken Adobo'));
      await tester.pump();

      expect(find.text('2'), findsOneWidget);
      await tester.tap(find.text('Add to cart'));
      await tester.pump();
      expect(addedQuantity, 2);
      expect(find.text('1'), findsOneWidget);
    },
  );

  testWidgets('discount badge shows savings and prices are styled', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MenuItemCard(
            item: testItem(discountedPrice: 50),
            onAdd: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('Discounted by ₱15.00'), findsOneWidget);
    expect(find.text('₱50.00'), findsOneWidget);
    expect(find.text('Discounted'), findsNothing);
    final oldPrice = tester.widget<Text>(find.text('₱65.00'));
    expect(oldPrice.style?.decoration, TextDecoration.lineThrough);
    expect(
      oldPrice.style?.color,
      Theme.of(tester.element(find.text('₱65.00')))
          .colorScheme
          .onSurfaceVariant,
    );
    final badge = tester.widget<DecoratedBox>(
      find.ancestor(
        of: find.text('Discounted by ₱15.00'),
        matching: find.byType(DecoratedBox),
      ),
    );
    expect((badge.decoration as BoxDecoration).color, Colors.red);
  });

  testWidgets('sold out status replaces the discounted status', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MenuItemCard(
            item: testItem(discountedPrice: 50, available: false),
            onAdd: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('Sold out'), findsOneWidget);
    expect(find.text('Discounted'), findsNothing);
  });

  testWidgets('menu card fits a narrow mobile viewport', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              MenuItemCard(
                item: testItem(discountedPrice: 50),
                onAdd: (_) {},
                onAddMore: (_) async => false,
              ),
            ],
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping a meal card opens add-ons with at least one meal', (
    tester,
  ) async {
    int? selectedMealQuantity;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MenuItemCard(
            item: testItem(),
            onAdd: (_) {},
            onAddMore: (quantity) async {
              selectedMealQuantity = quantity;
              return false;
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('Chicken Adobo'));
    await tester.pump();
    expect(selectedMealQuantity, 1);
  });
}
