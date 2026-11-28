import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_4/core/navigation_refresh_observer.dart';
import 'package:flutter_application_4/widgets/molecules/role_dropdown.dart';

void main() {
  testWidgets('shows a loading state for two seconds during navigation', (
    tester,
  ) async {
    final observer = NavigationRefreshObserver();

    await tester.pumpWidget(
      MaterialApp(
        navigatorObservers: [observer],
        home: Builder(
          builder: (context) => Scaffold(
            appBar: AppBar(title: const Text('Home')),
            body: NavigationLoadingBody(
              loading: observer.isLoading,
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => Scaffold(
                      appBar: AppBar(title: const Text('Destination app bar')),
                      body: NavigationLoadingBody(
                        loading: observer.isLoading,
                        child: const Text('Destination'),
                      ),
                    ),
                  ),
                ),
                child: const Text('Navigate'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Navigate'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(CircularProgressIndicator), findsWidgets);
    expect(find.text('Destination app bar'), findsOneWidget);
    expect(find.text('Destination'), findsNothing);

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.text('Destination'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('dropdown popup does not trigger the navigation loading state', (
    tester,
  ) async {
    final observer = NavigationRefreshObserver();
    var role = 'student';

    await tester.pumpWidget(
      MaterialApp(
        navigatorObservers: [observer],
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: NavigationLoadingBody(
              loading: observer.isLoading,
              child: RoleDropdown(
                value: role,
                onChanged: (value) => setState(() => role = value),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();

    expect(find.text('Staff member'), findsOneWidget);
    expect(observer.isLoading.value, isFalse);

    await tester.tap(find.text('Staff member'));
    await tester.pumpAndSettle();

    expect(role, 'staff');
    expect(observer.isLoading.value, isFalse);
  });
}
