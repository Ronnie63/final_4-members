import 'package:flutter/material.dart';
import 'package:flutter_application_4/widgets/molecules/profile_avatar.dart';
import 'package:flutter_application_4/widgets/organisms/profile_overview.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget profileFor({
    required String role,
    VoidCallback? onCartPressed,
    VoidCallback? onOrdersPressed,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: ProfileOverview(
          name: 'Taylor Student',
          email: 'taylor@example.com',
          photoUrl: '',
          role: role,
          uploadingPhoto: false,
          onChangePhoto: () {},
          onCartPressed: onCartPressed,
          onOrdersPressed: onOrdersPressed,
        ),
      ),
    );
  }

  testWidgets('student profile shows a lime badge and cart/order actions', (
    tester,
  ) async {
    await tester.pumpWidget(
      profileFor(role: 'student', onCartPressed: () {}, onOrdersPressed: () {}),
    );

    final name = tester.widget<Text>(find.text('Taylor Student'));
    expect(name.style?.fontWeight, FontWeight.bold);
    final namePosition = tester.getTopLeft(find.text('Taylor Student'));
    final avatarPosition = tester.getTopLeft(find.byType(ProfilePhoto));
    expect(namePosition.dx, avatarPosition.dx);
    expect(
      namePosition.dy,
      greaterThan(tester.getBottomLeft(find.byType(ProfilePhoto)).dy),
    );
    final badge = tester.widget<DecoratedBox>(
      find.ancestor(
        of: find.text('Student'),
        matching: find.byType(DecoratedBox),
      ),
    );
    expect((badge.decoration as BoxDecoration).color, Colors.lime);
    expect(
      tester.widget<Text>(find.text('Student')).style?.color,
      Colors.white,
    );
    expect(find.byIcon(Icons.shopping_cart_outlined), findsOneWidget);
    expect(find.byIcon(Icons.receipt_long_outlined), findsOneWidget);
    expect(find.text('Cart'), findsOneWidget);
    expect(find.text('Orders'), findsOneWidget);
    expect(
      tester.getSize(find.widgetWithText(FilledButton, 'Cart')).width,
      tester.getSize(find.widgetWithText(FilledButton, 'Orders')).width,
    );
  });

  testWidgets('staff profile shows a bold tomato badge without actions', (
    tester,
  ) async {
    await tester.pumpWidget(profileFor(role: 'staff'));

    final badge = tester.widget<DecoratedBox>(
      find.ancestor(
        of: find.text('Staff'),
        matching: find.byType(DecoratedBox),
      ),
    );
    expect((badge.decoration as BoxDecoration).color, const Color(0xFFFF6347));
    expect(
      tester.widget<Text>(find.text('Staff')).style?.fontWeight,
      FontWeight.bold,
    );
    expect(find.byIcon(Icons.shopping_cart_outlined), findsNothing);
    expect(find.byIcon(Icons.receipt_long_outlined), findsNothing);
  });
}
