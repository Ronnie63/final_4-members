import 'package:flutter/material.dart';
import 'package:flutter_application_4/models/menu_item.dart';
import 'package:flutter_application_4/widgets/organisms/menu_item_form_dialog.dart';
import 'package:flutter_test/flutter_test.dart';

Future<MenuItemDraft?> _submitForm(
  WidgetTester tester, {
  required String discountMode,
  required String discountValue,
}) async {
  MenuItemDraft? savedDraft;
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => showDialog<bool>(
              context: context,
              builder: (_) => MenuItemFormDialog(
                onSave: (draft) async => savedDraft = draft,
              ),
            ),
            child: const Text('Open form'),
          ),
        ),
      ),
    ),
  );

  await tester.tap(find.text('Open form'));
  await tester.pumpAndSettle();
  await tester.enterText(
    find.byKey(const ValueKey('menu-item-name')),
    'Pancit',
  );
  await tester.enterText(find.byKey(const ValueKey('menu-item-price')), '100');
  await tester.enterText(
    find.byKey(const ValueKey('menu-item-image-url')),
    'https://example.com/pancit.png',
  );
  await tester.ensureVisible(
    find.byKey(const ValueKey('menu-item-discount-toggle')),
  );
  await tester.tap(find.byKey(const ValueKey('menu-item-discount-toggle')));
  await tester.pumpAndSettle();

  if (discountMode == 'percent') {
    await tester.ensureVisible(
      find.byKey(const ValueKey('menu-item-discount-mode')),
    );
    await tester.tap(find.byKey(const ValueKey('menu-item-discount-mode')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Percentage').last);
    await tester.pumpAndSettle();
  }
  await tester.ensureVisible(
    find.byKey(const ValueKey('menu-item-discount-value')),
  );
  await tester.enterText(
    find.byKey(const ValueKey('menu-item-discount-value')),
    discountValue,
  );
  await tester.ensureVisible(find.text('Add item'));
  await tester.tap(find.text('Add item'));
  await tester.pumpAndSettle();
  return savedDraft;
}

void main() {
  testWidgets('stores a fixed discount as an amount off the regular price', (
    tester,
  ) async {
    final draft = await _submitForm(
      tester,
      discountMode: 'amount',
      discountValue: '10',
    );

    expect(draft?.name, 'Pancit');
    expect(draft?.category, 'Meals');
    expect(draft?.price, 100);
    expect(draft?.discountedPrice, 90);
    expect(draft?.discountType, 'amount');
    expect(draft?.discountValue, 10);
    expect(draft?.imageUrl, 'https://example.com/pancit.png');
  });

  testWidgets('calculates a percentage discount from the regular price', (
    tester,
  ) async {
    final draft = await _submitForm(
      tester,
      discountMode: 'percent',
      discountValue: '15',
    );

    expect(draft?.discountedPrice, 85);
    expect(draft?.discountType, 'percent');
    expect(draft?.discountValue, 15);
  });
}
