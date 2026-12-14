import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/customer.dart';
import '../models/delivery_order.dart';

class ApiException implements Exception {
  const ApiException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// REST client for https://dummyjson.com (real cloud API).
/// Orders = /carts, customers = /users.
class ApiService {
  ApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const String _baseUrl = 'https://dummyjson.com';
  static const Duration _timeout = Duration(seconds: 10);
  static const String _userFields = 'firstName,lastName,phone,address';

  /// Orders waiting for a courier.
  /// The two requests run in parallel (Future.wait).
  Future<List<DeliveryOrder>> fetchOrders() async {
    final results = await Future.wait([
      _get('/carts?limit=30'),
      _get('/users?limit=0&select=$_userFields'),
    ]);
    final carts = results[0]['carts'] as List<dynamic>? ?? const [];
    final users = {
      for (final u in results[1]['users'] as List<dynamic>? ?? const [])
        ((u as Map<String, dynamic>)['id'] as num).toInt(): Customer.fromApi(u),
    };

    return [
      for (final c in carts.cast<Map<String, dynamic>>())
        DeliveryOrder.fromApi(
          c,
          users[(c['userId'] as num).toInt()] ??
              Customer.fromApi({'id': c['userId']}),
        ),
    ];
  }

  /// One order, used by deep links on a cold start:
  /// narxoz://delivery/order/12
  Future<DeliveryOrder> fetchOrder(int id) async {
    final cart = await _get('/carts/$id');
    final userId = (cart['userId'] as num).toInt();
    final user = await _get('/users/$userId?select=$_userFields');
    return DeliveryOrder.fromApi(cart, Customer.fromApi(user));
  }

  Future<Map<String, dynamic>> _get(String path) async {
    try {
      final response =
          await _client.get(Uri.parse('$_baseUrl$path')).timeout(_timeout);
      if (response.statusCode == 404) {
        throw const ApiException('Order not found');
      }
      if (response.statusCode != 200) {
        throw ApiException('Server error (${response.statusCode})');
      }
      return jsonDecode(response.body) as Map<String, dynamic>;
    } on SocketException {
      throw const ApiException('No internet connection');
    } on TimeoutException {
      throw const ApiException('The server is taking too long to respond');
    } on FormatException {
      throw const ApiException('Invalid data from the server');
    } on http.ClientException {
      throw const ApiException('No internet connection');
    }
  }
}
