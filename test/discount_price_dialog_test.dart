import 'package:flutter/material.dart';
import 'package:flutter_application_4/models/menu_item.dart';
import 'package:flutter_application_4/widgets/organisms/discount_price_dialog.dart';
import 'package:flutter_test/flutter_test.dart';

MenuItem testItem({double? discountedPrice}) => MenuItem(
  id: 'item-1',
  name: 'Chicken Adobo',
  description: '',
  category: 'Meals',
  price: 65,
  discountedPrice: discountedPrice,
  available: true,
  imageUrl: '',
  createdAt: null,
  updatedAt: null,
);

void main() {
  testWidgets('staff can set a valid discounted price', (tester) async {
    double? savedPrice;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showDialog<bool>(
                context: context,
                builder: (_) => DiscountPriceDialog(
                  item: testItem(),
                  onSave: (price) async {
                    savedPrice = price;
                  },
                ),
              ),
              child: const Text('Edit discount'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Edit discount'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid discounted price.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '50');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(savedPrice, 50);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('staff can remove an existing discount', (tester) async {
    double? savedPrice = 50;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showDialog<bool>(
                context: context,
                builder: (_) => DiscountPriceDialog(
                  item: testItem(discountedPrice: 50),
                  onSave: (price) async {
                    savedPrice = price;
                  },
                ),
              ),
              child: const Text('Edit discount'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Edit discount'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove discount'));
    await tester.pumpAndSettle();

    expect(savedPrice, isNull);
  });
}
