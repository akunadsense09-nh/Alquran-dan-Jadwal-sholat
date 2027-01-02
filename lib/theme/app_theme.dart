import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  // ==========================================
  // 1. DEFINISI WARNA
  // ==========================================
  static const Color primaryColor = Color(0xFF047857); // Emerald Green
  static const Color primaryLightColor = Color(0xFF10B981); // Emerald untuk Dark Mode
  static const Color secondaryColor = Color(0xFFC9A227); // Gold Accent
  static const Color backgroundColorLight = Color(0xFFFAF7F2); // Cream
  static const Color backgroundColorDark = Color(0xFF0F1715); // Dark Slate
  static const Color surfaceColorDark = Color(0xFF182420); // Sedikit lebih terang dari background
  
  // ==========================================
  // 2. DEFINISI FONT (Sesuaikan dengan pubspec.yaml Anda)
  // ==========================================
  static const String _fontFamily = 'Poppins'; // Font utama UI (Latin/Indonesia)
  static const String _arabicFontFamily = 'Amiri'; // Font khusus teks Arab (Ganti jika pakai 'Scheherazade New' dll)

  /// Tema Terang (Light Mode)
  static ThemeData get lightTheme => ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryColor,
          brightness: Brightness.light,
          primary: primaryColor,
          secondary: secondaryColor,
          surface: backgroundColorLight,
        ),
        scaffoldBackgroundColor: backgroundColorLight,
        
        // PERBAIKAN 1: Tipografi Eksplisit
        textTheme: _buildTextTheme(Brightness.light),
        
        appBarTheme: const AppBarTheme(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          centerTitle: true,
          elevation: 0,
          scrolledUnderElevation: 1,
        ),
        
        cardTheme: CardThemeData(
          elevation: 2,
          shadowColor: Colors.black12,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        
        // PERBAIKAN 2: Input Decoration yang konsisten dengan tema
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFFF0F4F3), // Hijau sangat muda, bukan grey generic
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: primaryColor, width: 2),
          ),
        ),

        // PERBAIKAN 3: Styling Tombol agar Gold Accent bisa dipakai
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryColor,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
        ),
      );

  /// Tema Gelap (Dark Mode)
  static ThemeData get darkTheme => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryLightColor,
          brightness: Brightness.dark,
          primary: primaryLightColor,
          secondary: secondaryColor,
          surface: surfaceColorDark,
        ),
        scaffoldBackgroundColor: backgroundColorDark,
        
        // PERBAIKAN 1: Tipografi Eksplisit untuk Dark Mode
        textTheme: _buildTextTheme(Brightness.dark),
        
        appBarTheme: const AppBarTheme(
          backgroundColor: surfaceColorDark,
          foregroundColor: Colors.white,
          centerTitle: true,
          elevation: 0,
          scrolledUnderElevation: 1,
        ),
        
        cardTheme: CardThemeData(
          elevation: 0,
          color: surfaceColorDark,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFF2A3A34), width: 1), // Border halus agar card terlihat di dark mode
          ),
        ),
        
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: surfaceColorDark,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF2A3A34)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: primaryLightColor, width: 2),
          ),
        ),

        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryLightColor,
            foregroundColor: Colors.black87, // Kontras lebih baik di atas hijau terang
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
        ),
      );

  // ==========================================
  // 3. HELPER TIPOGRAFI
  // ==========================================
  static TextTheme _buildTextTheme(Brightness brightness) {
    final baseTextColor = brightness == Brightness.light ? Colors.black87 : Colors.white;
    final hintTextColor = brightness == Brightness.light ? Colors.black54 : Colors.white70;

    return TextTheme(
      displayLarge: TextStyle(fontFamily: _fontFamily, fontSize: 32, fontWeight: FontWeight.bold, color: baseTextColor),
      displayMedium: TextStyle(fontFamily: _fontFamily, fontSize: 28, fontWeight: FontWeight.bold, color: baseTextColor),
      titleLarge: TextStyle(fontFamily: _fontFamily, fontSize: 22, fontWeight: FontWeight.w600, color: baseTextColor),
      titleMedium: TextStyle(fontFamily: _fontFamily, fontSize: 16, fontWeight: FontWeight.w600, color: baseTextColor),
      bodyLarge: TextStyle(fontFamily: _fontFamily, fontSize: 16, color: baseTextColor),
      bodyMedium: TextStyle(fontFamily: _fontFamily, fontSize: 14, color: hintTextColor),
      
      // KHUSUS ARAB: Ukuran lebih besar dan font khusus
      headlineMedium: TextStyle(
        fontFamily: _arabicFontFamily, 
        fontSize: 28, 
        fontWeight: FontWeight.w400, 
        color: baseTextColor,
        height: 1.8, // Line height lebih renggang untuk keterbacaan Arab
      ),
    ).apply(
      fontFamily: _fontFamily,
      displayColor: baseTextColor,
      bodyColor: baseTextColor,
    );
  }

  /// [BONUS] Helper untuk membungkus teks Arab agar otomatis menggunakan styling yang benar
  static Widget arabicText(String text, {double? fontSize, Color? color, TextAlign textAlign = TextAlign.right}) {
    return Text(
      text,
      textAlign: textAlign,
      textDirection: TextDirection.rtl,
      style: TextStyle(
        fontFamily: _arabicFontFamily,
        fontSize: fontSize ?? 28,
        height: 1.8,
        color: color,
      ),
    );
  }
}
