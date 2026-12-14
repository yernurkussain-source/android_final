import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/delivery_job.dart';
import '../models/delivery_order.dart';

/// Offline persistence on disk (SharedPreferences + jsonEncode).
/// Created once in main() BEFORE runApp(), so all reads are synchronous.
class StorageService {
  StorageService._(this._prefs);

  final SharedPreferences _prefs;

  static const _themeKey = 'is_dark_theme';
  static const _jobsKey = 'delivery_jobs';
  static const _counterKey = 'order_counter';
  static const _feedKey = 'cached_orders';
  static const _feedTimeKey = 'cached_orders_time';
  static const _importedKey = 'moodcart_orders';

  static Future<StorageService> init() async =>
      StorageService._(await SharedPreferences.getInstance());

  // ---------- Theme ----------
  bool get isDarkTheme => _prefs.getBool(_themeKey) ?? false;
  Future<void> saveTheme(bool isDark) => _prefs.setBool(_themeKey, isDark);

  // ---------- Courier's jobs ----------
  List<DeliveryJob> loadJobs() {
    final raw = _prefs.getString(_jobsKey);
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List<dynamic>)
          .map((e) => DeliveryJob.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return []; // a broken cache must never crash the app
    }
  }

  Future<void> saveJobs(Iterable<DeliveryJob> jobs) => _prefs.setString(
        _jobsKey,
        jsonEncode(jobs.map((e) => e.toJson()).toList()),
      );

  /// How many orders the courier ever accepted (for the free-order rule).
  int get orderCounter => _prefs.getInt(_counterKey) ?? 0;
  Future<void> saveOrderCounter(int value) => _prefs.setInt(_counterKey, value);

  // ---------- Last orders from the API (offline mode) ----------
  List<DeliveryOrder> loadCachedOrders() => _decodeOrders(_feedKey);

  // ---------- Orders received from MoodCart (QR / deep link) ----------
  List<DeliveryOrder> loadImportedOrders() => _decodeOrders(_importedKey);

  Future<void> saveImportedOrders(List<DeliveryOrder> orders) => _prefs
      .setString(_importedKey, jsonEncode(orders.map((e) => e.toJson()).toList()));

  List<DeliveryOrder> _decodeOrders(String key) {
    final raw = _prefs.getString(key);
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List<dynamic>)
          .map((e) => DeliveryOrder.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  DateTime? get cachedOrdersTime =>
      DateTime.tryParse(_prefs.getString(_feedTimeKey) ?? '');

  Future<void> saveCachedOrders(List<DeliveryOrder> orders) async {
    await _prefs.setString(
        _feedKey, jsonEncode(orders.map((e) => e.toJson()).toList()));
    await _prefs.setString(_feedTimeKey, DateTime.now().toIso8601String());
  }
}
