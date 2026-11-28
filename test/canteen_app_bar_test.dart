import 'package:flutter/material.dart';
import 'package:flutter_application_4/core/app_theme.dart';
import 'package:flutter_application_4/widgets/organisms/canteen_app_bar.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('uses the shared app bar background color', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(appBar: CanteenAppBar(title: 'CanteenGo')),
      ),
    );

    final appBar = tester.widget<AppBar>(
      find.descendant(
        of: find.byType(CanteenAppBar),
        matching: find.byType(AppBar),
      ),
    );
    expect(
      appBar.backgroundColor,
      AppTheme.light.colorScheme.surfaceContainerHigh,
    );
  });
}
