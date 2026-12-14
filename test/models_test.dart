import 'package:final_pro/models/customer.dart';
import 'package:final_pro/models/delivery_job.dart';
import 'package:final_pro/models/delivery_order.dart';
import 'package:flutter_test/flutter_test.dart';

/// Shapes copied from https://dummyjson.com/carts and /users.
final cartJson = <String, dynamic>{
  'id': 12,
  'userId': 33,
  'total': 50,
  'discountedTotal': 45.5,
  'products': [
    {
      'id': 1,
      'title': 'Apple',
      'price': 2, // int on purpose
      'quantity': 3,
      'total': 6,
      'discountedTotal': 5.5,
      'thumbnail': 'https://example.com/apple.png',
    },
    {
      'id': 2,
      'title': 'Milk',
      'price': 4.99,
      'quantity': 1,
      'total': 4.99,
      'thumbnail': 'https://example.com/milk.png',
    },
  ],
};

final userJson = <String, dynamic>{
  'id': 33,
  'firstName': 'Aruzhan',
  'lastName': 'Sadykova',
  'phone': '+7 701 123 45 67',
  'address': {'address': '10 Abay Ave', 'city': 'Phoenix'},
};

void main() {
  test('cart + user from the API become a DeliveryOrder', () {
    final order = DeliveryOrder.fromApi(cartJson, Customer.fromApi(userJson));

    expect(order.id, 12);
    expect(order.total, 45.5);
    expect(order.items.first.price, isA<double>());
    expect(order.items.first.price, 2.0);
    expect(order.itemCount, 4);
    expect(order.customer.name, 'Aruzhan Sadykova');
    expect(order.customer.address, '10 Abay Ave, Almaty');
    expect(order.thumbnail, 'https://example.com/apple.png');
  });

  test('demo customers are placed around Almaty', () {
    for (var id = 1; id < 200; id++) {
      final (lat, lng) = Customer.demoLocation(id);
      expect(lat, inInclusiveRange(43.15, 43.33));
      expect(lng, inInclusiveRange(76.78, 77.00));
    }
  });

  test('DeliveryJob survives a JSON round trip', () {
    final order = DeliveryOrder.fromApi(cartJson, Customer.fromApi(userJson));
    final job = DeliveryJob(
      number: 15,
      order: order,
      status: JobStatus.delivered,
      isFree: true,
      acceptedAt: DateTime(2026, 12, 12, 18),
      deliveredAt: DateTime(2026, 12, 12, 18, 25),
      photoPath: '/proof.jpg',
      latitude: 43.2,
      longitude: 76.9,
    );

    final copy = DeliveryJob.fromJson(job.toJson());
    expect(copy, job);
    expect(copy.cashToCollect, 0); // free order
    expect(copy.deliveryTime, const Duration(minutes: 25));
    expect(copy.order.customer.phone, '+7 701 123 45 67');
  });
}
