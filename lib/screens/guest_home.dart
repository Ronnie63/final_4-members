import 'package:flutter/material.dart';

import '../core/navigation_refresh_observer.dart';
import '../widgets/organisms/canteen_app_bar.dart';
import 'login_screen.dart';
import 'student_screens/menu_screen.dart';

class GuestHome extends StatelessWidget {
  const GuestHome({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CanteenAppBar(
        title: 'CanteenGo',
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const LoginScreen(popOnSuccess: true),
              ),
            ),
            icon: const Icon(Icons.login),
            label: const Text('Log in'),
          ),
        ],
      ),
      body: const NavigationLoadingBody(
        child: MenuScreen(allowOrdering: false),
      ),
    );
  }
}
