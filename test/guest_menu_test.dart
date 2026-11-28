import 'package:flutter/material.dart';
import 'package:flutter_application_4/models/menu_item.dart';
import 'package:flutter_application_4/widgets/organisms/menu_item_card.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('guest menu item is browse-only', (tester) async {
    const item = MenuItem(
      id: 'menu-1',
      name: 'Chicken Adobo',
      description: '',
      category: 'Meals',
      price: 65,
      available: true,
      imageUrl: '',
      createdAt: null,
      updatedAt: null,
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MenuItemCard(item: item, allowOrdering: false),
        ),
      ),
    );

    expect(find.text('Chicken Adobo'), findsOneWidget);
    expect(find.byIcon(Icons.add_shopping_cart), findsNothing);
    expect(find.byIcon(Icons.add), findsNothing);
    expect(find.byIcon(Icons.remove), findsNothing);
  });
}
