import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/navigation_refresh_observer.dart';
import '../../providers/auth_provider.dart';
import '../../providers/menu_provider.dart';
import '../../widgets/molecules/profile_avatar.dart';
import '../../widgets/organisms/canteen_app_bar.dart';
import '../../widgets/organisms/menu_item_form_dialog.dart';
import '../user_profile_screen.dart';
import 'staff_menu_screen.dart';
import 'staff_orders_screen.dart';

class StaffHome extends StatefulWidget {
  const StaffHome({super.key});

  @override
  State<StaffHome> createState() => _StaffHomeState();
}

class _StaffHomeState extends State<StaffHome> {
  final _selectedTab = ValueNotifier(0);
  final _activeTab = ValueNotifier(0);
  bool _changingTab = false;

  @override
  void dispose() {
    _selectedTab.dispose();
    _activeTab.dispose();
    super.dispose();
  }

  Future<void> _selectTab(int index) async {
    if (index == _selectedTab.value || _changingTab) return;
    _changingTab = true;
    _selectedTab.value = index;
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (!mounted) return;
    _activeTab.value = index;
    await Future<void>.delayed(const Duration(milliseconds: 280));
    if (!mounted) return;
    _changingTab = false;
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    return Scaffold(
      appBar: CanteenAppBar(
        title: 'CanteenGo Staff',
        actions: [
          IconButton(
            tooltip: 'User profile',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const UserProfileScreen()),
            ),
            icon: UserProfileAvatar(
              uid: user?.uid ?? '',
              name: user?.displayName,
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: ValueListenableBuilder<int>(
            valueListenable: _selectedTab,
            builder: (context, selectedTab, _) => Row(
              children: [
                _StaffTabButton(
                  label: 'Orders',
                  isSelected: selectedTab == 0,
                  onPressed: () => _selectTab(0),
                ),
                _StaffTabButton(
                  label: 'Menu',
                  isSelected: selectedTab == 1,
                  onPressed: () => _selectTab(1),
                ),
              ],
            ),
          ),
        ),
      ),
      body: NavigationLoadingBody(
        child: ValueListenableBuilder<int>(
          valueListenable: _activeTab,
          builder: (context, tab, _) => AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: animation.drive(
                  Tween<Offset>(
                    begin: const Offset(0.02, 0),
                    end: Offset.zero,
                  ).chain(CurveTween(curve: Curves.easeOutCubic)),
                ),
                child: child,
              ),
            ),
            child: KeyedSubtree(
              key: ValueKey(tab),
              child: tab == 0
                  ? const StaffOrdersScreen()
                  : const StaffMenuScreen(),
            ),
          ),
        ),
      ),
      floatingActionButton: ValueListenableBuilder<int>(
        valueListenable: _selectedTab,
        builder: (context, tab, _) {
          if (tab != 1) return const SizedBox.shrink();
          return FloatingActionButton.extended(
            tooltip: 'Add menu item',
            icon: const Icon(Icons.add),
            label: const Text('Add item'),
            onPressed: () async {
              final menu = context.read<MenuProvider>();
              final saved = await showDialog<bool>(
                context: context,
                builder: (_) => MenuItemFormDialog(onSave: menu.saveMenuItem),
              );
              if (saved == true && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Menu item added')),
                );
              }
            },
          );
        },
      ),
    );
  }
}

class _StaffTabButton extends StatelessWidget {
  const _StaffTabButton({
    required this.label,
    required this.isSelected,
    required this.onPressed,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Expanded(
      child: InkWell(
        onTap: onPressed,
        child: SizedBox(
          height: 48,
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: isSelected
                          ? colorScheme.primary
                          : colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
              Container(
                height: 2,
                color: isSelected ? colorScheme.primary : Colors.transparent,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
