import 'package:flutter/material.dart';

class AppTheme {
  static const Color emerald = Color(0xFF047857);
  static const Color emeraldDark = Color(0xFF064E3B);
  static const Color softCream = Color(0xFFFAF7F2);
  static const Color goldAccent = Color(0xFFC9A227);
  static const Color darkBg = Color(0xFF0F1715);
  static const Color darkSurface = Color(0xFF182420);

  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: ColorScheme.fromSeed(
      seedColor: emerald,
      primary: emerald,
      secondary: goldAccent,
      surface: softCream,
    ),
    scaffoldBackgroundColor: softCream,
    appBarTheme: const AppBarTheme(
      backgroundColor: emerald,
      foregroundColor: Colors.white,
      centerTitle: true,
      elevation: 0,
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );

  static ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: ColorScheme.fromSeed(
      seedColor: emerald,
      brightness: Brightness.dark,
      primary: const Color(0xFF10B981),
      secondary: goldAccent,
      surface: darkSurface,
    ),
    scaffoldBackgroundColor: darkBg,
    appBarTheme: const AppBarTheme(
      backgroundColor: darkSurface,
      foregroundColor: Colors.white,
      centerTitle: true,
      elevation: 0,
    ),
    cardTheme: CardThemeData(
      color: darkSurface,
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}
