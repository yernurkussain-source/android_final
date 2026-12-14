import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../blocs/delivery_bloc.dart';
import '../blocs/delivery_state.dart';
import '../core/app_theme.dart';

/// Bottom navigation: Orders / Active / Map / Free / Profile.
class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      // Badges update on every screen at once (BlocBuilder):
      // accept an order on the detail screen -> "Active" badge grows.
      bottomNavigationBar: BlocBuilder<DeliveryBloc, DeliveryState>(
        buildWhen: (a, b) =>
            a.active.length != b.active.length ||
            a.isNextFree != b.isNextFree,
        builder: (context, s) {
          final active = s.active.length;
          return NavigationBar(
            selectedIndex: navigationShell.currentIndex,
            onDestinationSelected: (i) => navigationShell.goBranch(
              i,
              initialLocation: i == navigationShell.currentIndex,
            ),
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.inbox_outlined),
                selectedIcon: Icon(Icons.inbox),
                label: 'Orders',
              ),
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: active > 0,
                  label: Text('$active'),
                  child: const Icon(Icons.delivery_dining_outlined),
                ),
                selectedIcon: const Icon(Icons.delivery_dining),
                label: 'Active',
              ),
              const NavigationDestination(
                icon: Icon(Icons.map_outlined),
                selectedIcon: Icon(Icons.map),
                label: 'Map',
              ),
              NavigationDestination(
                // Green dot when the next order is free.
                icon: Badge(
                  isLabelVisible: s.isNextFree,
                  backgroundColor: AppTheme.freeGreen,
                  label: const Text('5'),
                  child: const Icon(Icons.card_giftcard_outlined),
                ),
                selectedIcon: const Icon(Icons.card_giftcard),
                label: 'Free',
              ),
              const NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: 'Profile',
              ),
            ],
          );
        },
      ),
    );
  }
}
