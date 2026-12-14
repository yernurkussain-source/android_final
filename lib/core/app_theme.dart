import 'package:flutter/material.dart';

class AppTheme {
  const AppTheme._();

  static const Color brand = Color(0xFFFF6B2C); // delivery orange
  static const Color freeGreen = Color(0xFF1DB954);

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final scheme =
        ColorScheme.fromSeed(seedColor: brand, brightness: brightness);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      appBarTheme: const AppBarTheme(centerTitle: false),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

/// "$12.50"
String formatPrice(double value) => '\$${value.toStringAsFixed(2)}';
