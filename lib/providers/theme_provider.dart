import 'package:flutter/material.dart';

import '../services/storage_service.dart';

class ThemeProvider extends ChangeNotifier {
  /// The saved value is read synchronously because StorageService
  /// was initialised before runApp() - no light/dark flash on start.
  ThemeProvider(this._storage) : _isDark = _storage.isDarkTheme;

  final StorageService _storage;
  bool _isDark;

  bool get isDark => _isDark;
  ThemeMode get themeMode => _isDark ? ThemeMode.dark : ThemeMode.light;

  void toggle() {
    _isDark = !_isDark;
    notifyListeners();
    _storage.saveTheme(_isDark);
  }
}
