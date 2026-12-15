import 'package:flutter/material.dart';

/// Light, eye-friendly white background with calm cobalt accent. Built-in widgets only.
ThemeData prayogTheme() {
  const bg = Colors.white;
  const onSurface = Color(0xFF1E242B);
  const onSurfaceVariant = Color(0xFF525E6B);
  final scheme = const ColorScheme.light(
    primary: Color(0xFF1D4ED8),
    onPrimary: Colors.white,
    secondary: Color(0xFF0F766E),
    onSecondary: Colors.white,
    tertiaryContainer: Color(0xFFEEF2FF),
    onTertiaryContainer: onSurface,
    surface: bg,
    onSurface: onSurface,
    onSurfaceVariant: onSurfaceVariant,
    surfaceContainerLowest: bg,
    surfaceContainerLow: Color(0xFFF8FAFC),
    surfaceContainer: Color(0xFFF5F7FA),
    surfaceContainerHigh: Color(0xFFEEF2F6),
    outline: Color(0xFFCBD5E1),
    outlineVariant: Color(0xFFE2E8F0),
    error: Color(0xFFC62828),
    onError: Colors.white,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: bg,
    appBarTheme: const AppBarTheme(
      backgroundColor: bg,
      foregroundColor: onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
    ),
    cardTheme: const CardThemeData(color: Color(0xFFF5F7FA), elevation: 0),
    inputDecorationTheme: const InputDecorationTheme(
      labelStyle: TextStyle(color: onSurfaceVariant),
      border: OutlineInputBorder(),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: Color(0xFFCBD5E1)),
      ),
    ),
  );
}
