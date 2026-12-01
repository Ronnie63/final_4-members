import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/app_theme.dart';
import 'core/navigation_refresh_observer.dart';
import 'providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/menu_provider.dart';
import 'providers/order_provider.dart';
import 'screens/guest_home.dart';
import 'screens/staff_screens/staff_home.dart';
import 'screens/student_screens/student_home.dart';
import 'services/auth_service.dart';
import 'services/firestore_service.dart';
import 'widgets/atoms/loading_state.dart';

class CanteenGoApp extends StatelessWidget {
  const CanteenGoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider(create: (_) => AuthService()),
        Provider(create: (_) => FirestoreService()),
        ChangeNotifierProvider(
          create: (c) => AuthProvider(c.read<AuthService>()),
        ),
      ],
      child: MaterialApp(
        title: 'CanteenGo',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        navigatorObservers: [navigationRefreshObserver],
        home: const AuthGate(),
      ),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final fs = context.read<FirestoreService>();

    switch (auth.status) {
      case AuthStatus.loading:
        return Scaffold(
          body: Center(child: LoadingState(onRefresh: auth.refresh)),
        );
      case AuthStatus.signedOut:
        return ChangeNotifierProvider(
          key: const ValueKey('guest'),
          create: (_) => MenuProvider(fs),
          child: const GuestHome(),
        );
      case AuthStatus.student:
        if (auth.user == null) {
          return Scaffold(
            body: Center(child: LoadingState(onRefresh: auth.refresh)),
          );
        }
        return MultiProvider(
          key: ValueKey('student-${auth.user!.uid}'),
          providers: [
            ChangeNotifierProvider(create: (_) => MenuProvider(fs)),
            ChangeNotifierProvider(create: (_) => CartProvider()),
            ChangeNotifierProvider(
              create: (_) => OrderProvider.student(fs, auth.user!.uid),
            ),
          ],
          child: const StudentHome(),
        );
      case AuthStatus.staff:
        if (auth.user == null) {
          return Scaffold(
            body: Center(child: LoadingState(onRefresh: auth.refresh)),
          );
        }
        return MultiProvider(
          key: ValueKey('staff-${auth.user!.uid}'),
          providers: [
            ChangeNotifierProvider(create: (_) => MenuProvider(fs)),
            ChangeNotifierProvider(create: (_) => OrderProvider.staff(fs)),
          ],
          child: const StaffHome(),
        );
      case AuthStatus.error:
        return Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    auth.error ?? 'Unable to verify account access.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: auth.refresh,
                    child: const Text('Retry'),
                  ),
                  TextButton(
                    onPressed: () => auth.logout(),
                    child: const Text('Sign out'),
                  ),
                ],
              ),
            ),
          ),
        );
    }
  }
}
