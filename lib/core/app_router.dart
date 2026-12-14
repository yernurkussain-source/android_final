import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import '../blocs/auth_cubit.dart';
import '../screens/active_screen.dart';
import '../screens/delivery_proof_screen.dart';
import '../screens/free_orders_screen.dart';
import '../screens/import_screen.dart';
import '../screens/login_screen.dart';
import '../screens/main_shell.dart';
import '../screens/map_screen.dart';
import '../screens/not_found_screen.dart';
import '../screens/order_detail_screen.dart';
import '../screens/orders_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/register_screen.dart';
import '../screens/scan_screen.dart';

/// Turns the AuthCubit stream into a Listenable,
/// so GoRouter re-checks [redirect] after every login / logout.
class _AuthRefresh extends ChangeNotifier {
  _AuthRefresh(Stream<Object?> stream) {
    _sub = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<Object?> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

/// Deep links ("delivery" is the host, the rest is the path):
///   narxoz://delivery/order/12        -> /order/12
///   narxoz://delivery/import?d=...    -> /import (order sent by MoodCart)
GoRouter createRouter(AuthCubit auth) => GoRouter(
      initialLocation: '/',
      refreshListenable: _AuthRefresh(auth.stream),
      errorBuilder: (context, state) => const NotFoundScreen(),
      redirect: (context, state) {
        final loggedIn = auth.isLoggedIn;
        final path = state.matchedLocation;
        final onAuthPage = path == '/login' || path == '/register';

        // Not logged in -> login, remember where the courier wanted to go
        // (for example a deep link opened on a cold start).
        if (!loggedIn && !onAuthPage) {
          // Keep the query too (?d=... of a MoodCart import link).
          final from = Uri(
            path: state.uri.path,
            query: state.uri.query.isEmpty ? null : state.uri.query,
          ).toString();
          return from == '/'
              ? '/login'
              : '/login?from=${Uri.encodeComponent(from)}';
        }
        if (loggedIn && onAuthPage) {
          return state.uri.queryParameters['from'] ?? '/';
        }
        return null;
      },
      routes: [
        GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
        GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) =>
              MainShell(navigationShell: navigationShell),
          branches: [
            StatefulShellBranch(routes: [
              GoRoute(path: '/', builder: (_, _) => const OrdersScreen()),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(path: '/active', builder: (_, _) => const ActiveScreen()),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(path: '/map', builder: (_, _) => const MapScreen()),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(
                  path: '/free', builder: (_, _) => const FreeOrdersScreen()),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(
                  path: '/profile', builder: (_, _) => const ProfileScreen()),
            ]),
          ],
        ),
        GoRoute(
          path: '/order/:id',
          builder: (context, state) {
            final id = int.tryParse(state.pathParameters['id'] ?? '');
            if (id == null) return const NotFoundScreen();
            return OrderDetailScreen(orderId: id);
          },
        ),
        GoRoute(path: '/scan', builder: (_, _) => const ScanScreen()),
        GoRoute(
          path: '/import',
          builder: (context, state) =>
              ImportScreen(data: state.uri.queryParameters['d'] ?? ''),
        ),
        GoRoute(
          path: '/deliver/:id',
          builder: (context, state) {
            final id = int.tryParse(state.pathParameters['id'] ?? '');
            if (id == null) return const NotFoundScreen();
            return DeliveryProofScreen(orderId: id);
          },
        ),
      ],
    );
