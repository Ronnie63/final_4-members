import 'package:flutter/material.dart';
import 'package:flutter_application_4/models/menu_item.dart';
import 'package:flutter_application_4/widgets/organisms/add_ons_dialog.dart';
import 'package:flutter_test/flutter_test.dart';

MenuItem item({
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
  testWidgets('add-on dialog totals and returns selected quantities', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Map<String, int>? selection;
    final meal = item(
      id: 'meal',
      name: 'Chicken Adobo',
      category: 'Meals',
      price: 65,
    );
    final drink = item(
      id: 'drink',
      name: 'Iced Tea',
      category: 'Drinks',
      price: 20,
    );
    final snack = item(
      id: 'snack',
      name: 'Siomai',
      category: 'Snacks',
      price: 35,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async {
                  selection = await showDialog<Map<String, int>>(
                    context: context,
                    builder: (_) => AddOnsDialog(
                      meal: meal,
                      mealQuantity: 1,
                      drinks: [drink],
                      snacks: [snack],
                    ),
                  );
                },
                child: const Text('Open picker'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open picker'));
    await tester.pumpAndSettle();
    expect(find.text('₱65.00'), findsOneWidget);
    expect(find.byTooltip('Select Iced Tea'), findsOneWidget);

    await tester.tap(find.byTooltip('Select Iced Tea'));
    await tester.pump();
    expect(find.byTooltip('Add one Iced Tea'), findsOneWidget);
    await tester.tap(find.byTooltip('Select Siomai'));
    await tester.pump();
    expect(find.text('₱120.00'), findsOneWidget);

    await tester.tap(find.text('Add to cart'));
    await tester.pumpAndSettle();
    expect(selection, {'drink': 1, 'snack': 1});
  });
}
