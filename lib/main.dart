import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart'; // 1. Tambahkan ini
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart'; // 2. Tambahkan ini untuk simpan tema
import 'screens/main_shell.dart';
import 'theme/app_theme.dart';
import 'services/admob_service.dart';

Future<void> main() async {
  // Pastikan binding diinisialisasi sebelum pemanggilan async
  WidgetsFlutterBinding.ensureInitialized();
  
  try {
    await initializeDateFormatting('id_ID', null);
    Intl.defaultLocale = 'id_ID';
  } catch (error, stack) {
    debugPrint('⚠️ Inisialisasi locale gagal: $error');
    debugPrintStack(stackTrace: stack);
  }

  // Inisialisasi layanan dengan penanganan error yang aman
  await _initializeServices();
  
  runApp(const NurQalbuApp());
}

Future<void> _initializeServices() async {
  try {
    await AdMobService.initialize();
    debugPrint('✅ Layanan AdMob berhasil diinisialisasi.');
  } catch (e) {
    debugPrint('❌ Gagal menginisialisasi AdMob: $e');
    // Jangan throw error agar aplikasi tetap bisa berjalan meski iklan gagal dimuat
  }
}

class NurQalbuApp extends StatefulWidget {
  const NurQalbuApp({super.key});

  @override
  State<NurQalbuApp> createState() => _NurQalbuAppState();
}

class _NurQalbuAppState extends State<NurQalbuApp> {
  ThemeMode _themeMode = ThemeMode.system;

  @override
  void initState() {
    super.initState();
    _loadThemePreference();
  }

  // 3. Muat preferensi tema dari penyimpanan lokal
  Future<void> _loadThemePreference() async {
    final prefs = await SharedPreferences.getInstance();
    final isDark = prefs.getBool('isDarkMode') ?? false;
    setState(() {
      _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    });
  }

  // 4. Simpan preferensi tema saat diubah
  Future<void> _toggleTheme() async {
    final newThemeMode = _themeMode == ThemeMode.dark 
        ? ThemeMode.light 
        : ThemeMode.dark;
        
    setState(() {
      _themeMode = newThemeMode;
    });
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDarkMode', newThemeMode == ThemeMode.dark);
  }

  @override
  void dispose() {
    // Catatan: Biasanya AdMob tidak perlu di-dispose secara manual jika berupa singleton global,
    // tapi jika kelas AdMobService Anda memiliki logika cleanup khusus, ini bisa dipertahankan.
    AdMobService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Nur Qalbu',
      debugShowCheckedModeBanner: false,
      
      // 5. Tambahkan konfigurasi lokalisasi agar widget bawaan Flutter (dialog, date picker) ikut berbahasa Indonesia
      locale: const Locale('id', 'ID'),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('id', 'ID'),
        Locale('en', 'US'), // Fallback ke Inggris jika perlu
      ],
      
      theme: AppTheme.lightTheme, 
      darkTheme: AppTheme.darkTheme, 
      themeMode: _themeMode,
      home: MainShell(onToggleTheme: _toggleTheme),
    );
  }
}
