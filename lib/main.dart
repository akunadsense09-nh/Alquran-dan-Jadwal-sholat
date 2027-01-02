
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/main_shell.dart';
import 'theme/app_theme.dart';
import 'services/admob_service.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inisialisasi format tanggal Indonesia.
  try {
    await initializeDateFormatting('id_ID', null);
    Intl.defaultLocale = 'id_ID';
  } catch (error, stack) {
    debugPrint('Inisialisasi locale gagal: $error');
    debugPrintStack(stackTrace: stack);
  }

  // Inisialisasi seluruh layanan sebelum runApp().
  await _initializeServices();

  runApp(const NurQalbuApp());
}

/// Inisialisasi layanan aplikasi.
Future<void> _initializeServices() async {
  // Inisialisasi notifikasi.
  try {
    await NotificationService.instance.init();
    debugPrint('Notifikasi berhasil diinisialisasi.');
  } catch (error, stack) {
    debugPrint('Gagal menginisialisasi notifikasi: $error');
    debugPrintStack(stackTrace: stack);
  }

  // Inisialisasi AdMob.
  try {
    await AdMobService.initialize();
    debugPrint('AdMob berhasil diinisialisasi.');
  } catch (error, stack) {
    debugPrint('Gagal menginisialisasi AdMob: $error');
    debugPrintStack(stackTrace: stack);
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

  /// Memuat preferensi tema dari penyimpanan lokal.
  Future<void> _loadThemePreference() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isDark = prefs.getBool('isDarkMode') ?? false;

      if (!mounted) return;

      setState(() {
        _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
      });
    } catch (error) {
      debugPrint('Gagal memuat preferensi tema: $error');
    }
  }

  /// Mengubah dan menyimpan tema aplikasi.
  Future<void> _toggleTheme() async {
    final newThemeMode = _themeMode == ThemeMode.dark
        ? ThemeMode.light
        : ThemeMode.dark;

    setState(() {
      _themeMode = newThemeMode;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(
        'isDarkMode',
        newThemeMode == ThemeMode.dark,
      );
    } catch (error) {
      debugPrint('Gagal menyimpan preferensi tema: $error');
    }
  }

  @override
  void dispose() {
    AdMobService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Nur Qalbu',
      debugShowCheckedModeBanner: false,

      // Bahasa aplikasi.
      locale: const Locale('id', 'ID'),

      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],

      supportedLocales: const [
        Locale('id', 'ID'),
        Locale('en', 'US'),
      ],

      // Tema aplikasi.
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: _themeMode,

      // Halaman utama.
      home: MainShell(
        onToggleTheme: _toggleTheme,
      ),
    );
  }
}
