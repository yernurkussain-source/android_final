import 'package:flutter/foundation.dart';

import '../models/delivery_order.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';

enum LoadState { loading, success, error }

/// Orders from the API that wait for a courier.
/// Loading -> Success / Error. If the network fails but we have a saved copy,
/// the saved orders are shown with an "offline" note.
class OrdersFeedProvider extends ChangeNotifier {
  OrdersFeedProvider(this._api, this._storage)
      : _imported = _storage.loadImportedOrders();

  final ApiService _api;
  final StorageService _storage;

  LoadState _state = LoadState.loading;
  List<DeliveryOrder> _orders = [];

  /// Orders received from MoodCart (newest first), saved on disk.
  final List<DeliveryOrder> _imported;
  String _errorMessage = '';
  String _query = '';
  bool _isOffline = false;

  LoadState get state => _state;
  String get errorMessage => _errorMessage;
  String get query => _query;

  /// true = showing the copy saved on disk.
  bool get isOffline => _isOffline;
  DateTime? get savedAt => _storage.cachedOrdersTime;

  /// MoodCart orders first, then the API ones.
  List<DeliveryOrder> get allOrders => List.unmodifiable([..._imported, ..._orders]);

  /// Filtered by the search query (customer, address or order id).
  List<DeliveryOrder> get orders {
    if (_query.isEmpty) return allOrders;
    final q = _query.toLowerCase();
    return allOrders
        .where((o) =>
            o.customer.name.toLowerCase().contains(q) ||
            o.customer.address.toLowerCase().contains(q) ||
            '${o.id}' == q)
        .toList();
  }

  /// [silent] = pull-to-refresh: keep the old list on screen.
  /// Returns false if the request failed.
  Future<bool> fetchOrders({bool silent = false}) async {
    if (!silent || _orders.isEmpty) {
      _state = LoadState.loading;
      notifyListeners();
    }
    try {
      _orders = await _api.fetchOrders();
      _isOffline = false;
      _state = LoadState.success;
      await _storage.saveCachedOrders(_orders);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e is ApiException ? e.message : 'Something went wrong';
      if (_orders.isEmpty) _orders = _storage.loadCachedOrders();
      // Something to show (saved API orders or MoodCart orders) -> list with
      // an "offline" note; nothing at all -> error screen with Retry.
      _isOffline = allOrders.isNotEmpty;
      _state = allOrders.isEmpty ? LoadState.error : LoadState.success;
      notifyListeners();
      return false;
    }
  }

  void search(String query) {
    final trimmed = query.trim();
    if (trimmed == _query) return;
    _query = trimmed;
    notifyListeners();
  }

  /// Adds an order scanned from MoodCart. Returns false if it already exists.
  bool importOrder(DeliveryOrder order) {
    if (_imported.any((o) => o.id == order.id)) return false;
    _imported.insert(0, order);
    notifyListeners();
    _storage.saveImportedOrders(_imported);
    return true;
  }

  /// Live order from Firestore: adds a new one (returns true) or replaces
  /// the saved copy when MoodCart sent it again (address changed).
  bool upsertOrder(DeliveryOrder order) {
    final index = _imported.indexWhere((o) => o.id == order.id);
    if (index == -1) return importOrder(order);
    _imported[index] = order;
    notifyListeners();
    _storage.saveImportedOrders(_imported);
    return false;
  }

  /// Detail screen / deep link on a cold start.
  Future<DeliveryOrder> getOrder(int id) async {
    for (final o in allOrders) {
      if (o.id == id) return o;
    }
    return _api.fetchOrder(id);
  }
}
