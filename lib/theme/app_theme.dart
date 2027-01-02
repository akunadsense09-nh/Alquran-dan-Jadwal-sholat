import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  // Warna dasar aplikasi
  static const Color primaryColor = Color(0xFF047857); // Emerald Green
  static const Color secondaryColor = Color(0xFFC9A227); // Gold Accent
  static const Color backgroundColorLight = Color(0xFFFAF7F2); // Cream
  static const Color backgroundColorDark = Color(0xFF0F1715); // Dark Slate
  static const Color appBarColorLight = Color(0xFF047857);
  static const Color appBarColorDark = Color(0xFF182420);

  /// Tema Terang (Light Mode)
  static ThemeData get lightTheme => ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryColor,
          brightness: Brightness.light,
          primary: primaryColor,
          secondary: secondaryColor,
        ),
        scaffoldBackgroundColor: backgroundColorLight,
        appBarTheme: const AppBarTheme(
          backgroundColor: appBarColorLight,
          foregroundColor: Colors.white,
          centerTitle: true,
          elevation: 0,
        ),
        cardTheme: CardThemeData(
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.grey.shade100,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
      );

  /// Tema Gelap (Dark Mode)
  static ThemeData get darkTheme => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryColor,
          brightness: Brightness.dark,
          primary: const Color(0xFF10B981), // Lighter green for dark mode
          secondary: secondaryColor,
        ),
        scaffoldBackgroundColor: backgroundColorDark,
        appBarTheme: const AppBarTheme(
          backgroundColor: appBarColorDark,
          foregroundColor: Colors.white,
          centerTitle: true,
          elevation: 0,
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          color: const Color(0xFF1E2924), // Slightly lighter than background
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF1E2924),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
      );
}
