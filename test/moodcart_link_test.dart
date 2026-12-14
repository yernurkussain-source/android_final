import 'dart:convert';

import 'package:final_pro/models/moodcart_link.dart';
import 'package:final_pro/providers/orders_feed_provider.dart';
import 'package:final_pro/services/api_service.dart';
import 'package:final_pro/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';

/// Builds the link exactly like MoodCart does (services/courier_link.dart).
String moodCartLink(Map<String, dynamic> json) =>
    'narxoz://delivery/import?d=${base64Url.encode(utf8.encode(jsonEncode(json)))}';

void main() {
  final payload = <String, dynamic>{
    'v': 1,
    'id': 1765550000,
    'n': 'Azamat',
    'a': 'Zhandosov 55, Almaty',
    't': 119.8,
    'i': [
      ['Headphones', 59.9, 2, 'https://example.com/h.jpg'],
      ['Notebook', 4, 1], // int price, no picture
    ],
  };

  test('a MoodCart QR / deep link becomes a delivery order', () {
    final order = MoodCartLink.parse(moodCartLink(payload));

    expect(order.id, 1765550000);
    expect(order.fromMoodCart, isTrue);
    expect(order.customer.name, 'Azamat');
    expect(order.customer.address, 'Zhandosov 55, Almaty');
    expect(order.total, 119.8);
    expect(order.itemCount, 3);
    expect(order.items.last.price, 4.0);
    expect(order.items.last.thumbnail, '');
  });

  test('only the "d" value works too', () {
    final d = Uri.parse(moodCartLink(payload)).queryParameters['d']!;
    expect(MoodCartLink.parse(d).id, 1765550000);
  });

  test('random QR codes are rejected', () {
    expect(() => MoodCartLink.parse('https://google.com'),
        throwsFormatException);
    expect(() => MoodCartLink.parse(moodCartLink({...payload, 'v': 99})),
        throwsFormatException);
  });

  test('a live order sent twice is updated, not duplicated', () async {
    SharedPreferences.setMockInitialValues({});
    final feed = OrdersFeedProvider(ApiService(), await StorageService.init());

    expect(feed.upsertOrder(MoodCartLink.parse(moodCartLink(payload))), isTrue);
    final moved = {...payload, 'a': 'Abay 10, Almaty'};
    expect(feed.upsertOrder(MoodCartLink.parse(moodCartLink(moved))), isFalse);

    expect(feed.allOrders, hasLength(1));
    expect(feed.allOrders.single.customer.address, 'Abay 10, Almaty');
  });
}
