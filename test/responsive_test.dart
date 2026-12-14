import 'dart:convert';

import 'package:final_pro/blocs/auth_cubit.dart';
import 'package:final_pro/blocs/auth_state.dart';
import 'package:final_pro/blocs/delivery_bloc.dart';
import 'package:final_pro/blocs/delivery_event.dart';
import 'package:final_pro/core/app_theme.dart';
import 'package:final_pro/providers/orders_feed_provider.dart';
import 'package:final_pro/providers/theme_provider.dart';
import 'package:final_pro/screens/active_screen.dart';
import 'package:final_pro/screens/delivery_proof_screen.dart';
import 'package:final_pro/screens/free_orders_screen.dart';
import 'package:final_pro/screens/import_screen.dart';
import 'package:final_pro/screens/login_screen.dart';
import 'package:final_pro/screens/map_screen.dart';
import 'package:final_pro/screens/order_detail_screen.dart';
import 'package:final_pro/screens/orders_screen.dart';
import 'package:final_pro/screens/profile_screen.dart';
import 'package:final_pro/screens/register_screen.dart';
import 'package:final_pro/services/api_service.dart';
import 'package:final_pro/services/storage_service.dart';
import 'package:final_pro/widgets/delivery_map.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Long names on purpose: they must be cut with "..." and never overflow.
const _longName = 'Aleksandra-Margarita Konstantinopolskaya';

Map<String, dynamic> _cart(int id) => {
      'id': id,
      'userId': id,
      'total': 1234.5,
      'discountedTotal': 1111.11,
      'products': [
        for (var i = 1; i <= 4; i++)
          {
            'id': i,
            'title': 'Extra large family pack of organic product number $i',
            'price': 99, // int on purpose
            'quantity': 12,
            'discountedTotal': 1188.0,
            'thumbnail': 'https://example.com/$i.png',
          },
      ],
    };

Map<String, dynamic> _user(int id) => {
      'id': id,
      'firstName': _longName,
      'lastName': 'Surname',
      'phone': '+7 701 000 00 00',
      'address': {'address': 'Very long street name 12345, building 7'},
    };

/// Fake server: no internet in tests.
final _api = ApiService(
  client: MockClient((request) async {
    final path = request.url.path;
    final body = switch (path) {
      '/carts' => {'carts': [for (var i = 1; i <= 6; i++) _cart(i)]},
      '/users' => {'users': [for (var i = 1; i <= 6; i++) _user(i)]},
      _ when path.startsWith('/carts/') => _cart(1),
      _ => _user(1),
    };
    return http.Response(jsonEncode(body), 200);
  }),
);

/// MoodCart import link with long data.
String _importLink() {
  final json = {
    'v': 1,
    'id': 1765550000,
    'n': _longName,
    'a': 'Zhandosov street 55, Narxoz University, Almaty',
    't': 999.99,
    'i': [
      ['Wireless noise cancelling headphones', 59.9, 2, ''],
    ],
  };
  return base64Url.encode(utf8.encode(jsonEncode(json)));
}

const _sizes = {
  'small phone 320x568': Size(320, 568),
  'big phone 430x932': Size(430, 932),
  'tablet 1024x1366': Size(1024, 1366),
};

void main() {
  setUpAll(() => DeliveryMap.showTiles = false);

  for (final size in _sizes.entries) {
    testWidgets('no overflow on every screen — ${size.key}', (tester) async {
      tester.view.physicalSize = size.value;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      // Real async work (fake HTTP, SharedPreferences) runs outside the
      // test's fake clock, so it can never get stuck.
      SharedPreferences.setMockInitialValues({});
      late final StorageService storage;
      late final OrdersFeedProvider feed;
      await tester.runAsync(() async {
        storage = await StorageService.init();
        feed = OrdersFeedProvider(_api, storage);
        await feed.fetchOrders();
      });
      final orders = feed.allOrders;
      expect(orders, hasLength(6));

      // 6 accepted orders: #5 is FREE, one delivered, the rest active.
      final deliveries = DeliveryBloc(storage);
      for (final o in orders) {
        deliveries.add(AcceptOrder(o));
      }
      await tester.pump();
      deliveries
        ..add(PickUpOrder(orders[0].id))
        ..add(CompleteDelivery(orders[0].id, photoPath: '/none.jpg'))
        ..add(PickUpOrder(orders[1].id));
      await tester.pump();

      final screens = <String, Widget>{
        'Orders': const OrdersScreen(),
        'Order detail (free)': OrderDetailScreen(orderId: orders[4].id),
        'Order detail (delivered)': OrderDetailScreen(orderId: orders[0].id),
        'Active': const ActiveScreen(),
        'Map': const MapScreen(),
        'Free orders': const FreeOrdersScreen(),
        'Profile': const ProfileScreen(),
        'Delivery proof': DeliveryProofScreen(orderId: orders[1].id),
        'Import from MoodCart': ImportScreen(data: _importLink()),
        'Login': const LoginScreen(),
        'Register': const RegisterScreen(),
      };

      for (final screen in screens.entries) {
        // Shown only if the test fails: tells which screen was open.
        printOnFailure('Screen: ${screen.key} on ${size.key}');
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (_) => ThemeProvider(storage)),
              ChangeNotifierProvider.value(value: feed),
              BlocProvider(
                create: (_) => AuthCubit(
                  restored: const AuthSuccess(_longName, 'courier@narxoz.kz'),
                ),
              ),
              BlocProvider.value(value: deliveries),
            ],
            child: MaterialApp(
              theme: AppTheme.light(),
              home: screen.value,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 300));

        expect(tester.takeException(), isNull,
            reason: '${screen.key} on ${size.key}');
      }

      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(deliveries.close);
    }, timeout: const Timeout(Duration(minutes: 2)));
  }
}
