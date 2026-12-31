import 'package:flutter/material.dart';

class AppTheme {
  static const navy = Color(0xFF102A56);
  static const red = Color(0xFFD62839);

  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: navy,
      brightness: brightness,
    ).copyWith(secondary: red);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      appBarTheme: AppBarTheme(backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary),
      cardTheme: const CardThemeData(
        margin: EdgeInsets.all(8),
        clipBehavior: Clip.antiAlias,
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
      ),
    );
  }
}
