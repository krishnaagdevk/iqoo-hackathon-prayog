import 'package:flutter/material.dart';

/// Dark, high contrast, yellow accent. Built-in widgets only.
ThemeData prayogTheme() {
  const bg = Color(0xFF101418);
  final scheme = const ColorScheme.dark(
    primary: Color(0xFFFFC83D),
    onPrimary: Color(0xFF1A1400),
    secondary: Color(0xFF9ECBFF),
    surface: bg,
    error: Color(0xFFFF8A80),
    onSurfaceVariant: Color(0xFFC9D1D9),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: bg,
    appBarTheme: const AppBarTheme(
      backgroundColor: bg,
      foregroundColor: Colors.white,
    ),
    cardTheme: const CardThemeData(color: Color(0xFF1B222A)),
    inputDecorationTheme: const InputDecorationTheme(
      labelStyle: TextStyle(color: Color(0xFFC9D1D9)),
      border: OutlineInputBorder(),
    ),
  );
}
