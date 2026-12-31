import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/cart/presentation/cart_controller.dart';

/// The five main tabs. Uses a bottom bar on phones and a rail when wide.
class AppShell extends ConsumerWidget {
  const AppShell({required this.shell, super.key});

  static const _railBreakpoint = 720.0;

  static const _tabs = [
    (label: 'Home', icon: Icons.home_outlined, active: Icons.home_rounded),
    (label: 'Browse', icon: Icons.search_rounded, active: Icons.search_rounded),
    (
      label: 'Wishlist',
      icon: Icons.favorite_border_rounded,
      active: Icons.favorite_rounded,
    ),
    (
      label: 'Cart',
      icon: Icons.shopping_bag_outlined,
      active: Icons.shopping_bag_rounded,
    ),
    (
      label: 'Account',
      icon: Icons.person_outline_rounded,
      active: Icons.person_rounded,
    ),
  ];

  final StatefulNavigationShell shell;

  void _select(int index) =>
      shell.goBranch(index, initialLocation: index == shell.currentIndex);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartCount = ref.watch(cartCountProvider);
    Widget icon(String label, IconData data) => label == 'Cart'
        ? Badge.count(
            count: cartCount,
            isLabelVisible: cartCount > 0,
            child: Icon(data),
          )
        : Icon(data);

    final wide = MediaQuery.sizeOf(context).width >= _railBreakpoint;
    return PopScope(
      // Back returns to Home before it leaves the app.
      canPop: shell.currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _select(0);
      },
      child: Scaffold(
        body: wide
            ? Row(
                children: [
                  NavigationRail(
                    selectedIndex: shell.currentIndex,
                    onDestinationSelected: _select,
                    labelType: NavigationRailLabelType.all,
                    destinations: [
                      for (final tab in _tabs)
                        NavigationRailDestination(
                          icon: icon(tab.label, tab.icon),
                          selectedIcon: icon(tab.label, tab.active),
                          label: Text(tab.label),
                        ),
                    ],
                  ),
                  Expanded(child: shell),
                ],
              )
            : shell,
        bottomNavigationBar: wide
            ? null
            : NavigationBar(
                selectedIndex: shell.currentIndex,
                onDestinationSelected: _select,
                destinations: [
                  for (final tab in _tabs)
                    NavigationDestination(
                      icon: icon(tab.label, tab.icon),
                      selectedIcon: icon(tab.label, tab.active),
                      label: tab.label,
                    ),
                ],
              ),
      ),
    );
  }
}
