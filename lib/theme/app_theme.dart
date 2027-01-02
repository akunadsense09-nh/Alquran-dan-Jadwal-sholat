
import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  // ==========================================
  // WARNA UTAMA NUR QALBU
  // ==========================================

  static const Color green = Color(0xFF087F5B);
  static const Color emerald = Color(0xFF1B5E20);
  static const Color goldAccent = Color(0xFFC9A227);

  static const Color primaryGreen = Color(0xFF087F5B);
  static const Color darkGreen = Color(0xFF075C45);
  static const Color lightGreen = Color(0xFFE8F5E9);

  static const Color backgroundLight = Color(0xFFF7FAF8);
  static const Color surfaceLight = Colors.white;

  static const Color textPrimary = Color(0xFF202820);
  static const Color textSecondary = Color(0xFF757575);

  // ==========================================
  // TEMA TERANG
  // ==========================================

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: backgroundLight,
      primaryColor: primaryGreen,

      colorScheme: const ColorScheme.light(
        primary: primaryGreen,
        onPrimary: Colors.white,
        secondary: goldAccent,
        onSecondary: Colors.black,
        surface: surfaceLight,
        onSurface: textPrimary,
        error: Color(0xFFB3261E),
      ),

      appBarTheme: const AppBarTheme(
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(
          color: Colors.white,
        ),
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),

      cardTheme: CardThemeData(
        color: surfaceLight,
        elevation: 2,
        margin: const EdgeInsets.symmetric(
          horizontal: 8,
          vertical: 6,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryGreen,
          foregroundColor: Colors.white,
          elevation: 1,
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 14,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryGreen,
          side: const BorderSide(
            color: primaryGreen,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryGreen,
        ),
      ),

      floatingActionButtonTheme:
          const FloatingActionButtonThemeData(
        backgroundColor: goldAccent,
        foregroundColor: Colors.white,
      ),

      dividerTheme: const DividerThemeData(
        color: Color(0xFFE0E0E0),
        thickness: 1,
        space: 1,
      ),

      sliderTheme: SliderThemeData(
        activeTrackColor: emerald,
        thumbColor: emerald,
        inactiveTrackColor: lightGreen,
        overlayColor: emerald.withValues(alpha: 0.12),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: Color(0xFFE0E0E0),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: Color(0xFFE0E0E0),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: primaryGreen,
            width: 1.5,
          ),
        ),
      ),

      bottomNavigationBarTheme:
          const BottomNavigationBarThemeData(
        selectedItemColor: primaryGreen,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),

      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  // ==========================================
  // TEMA GELAP
  // ==========================================

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF101A15),
      primaryColor: emerald,

      colorScheme: const ColorScheme.dark(
        primary: Color(0xFF66BB6A),
        onPrimary: Colors.black,
        secondary: goldAccent,
        onSecondary: Colors.black,
        surface: Color(0xFF1B2921),
        onSurface: Color(0xFFF1F5F2),
        error: Color(0xFFCF6679),
      ),

      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF14251B),
        foregroundColor: Colors.white,
        elevation: 0,
      ),

      cardTheme: CardThemeData(
        color: const Color(0xFF1B2921),
        elevation: 2,
        margin: const EdgeInsets.symmetric(
          horizontal: 8,
          vertical: 6,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: emerald,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 14,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),

      sliderTheme: SliderThemeData(
        activeTrackColor: const Color(0xFF66BB6A),
        thumbColor: const Color(0xFF66BB6A),
        inactiveTrackColor: Colors.white24,
      ),

      dividerTheme: const DividerThemeData(
        color: Colors.white12,
        thickness: 1,
      ),

      bottomNavigationBarTheme:
          const BottomNavigationBarThemeData(
        selectedItemColor: Color(0xFF66BB6A),
        unselectedItemColor: Colors.white54,
        type: BottomNavigationBarType.fixed,
      ),
    );
  }
}
