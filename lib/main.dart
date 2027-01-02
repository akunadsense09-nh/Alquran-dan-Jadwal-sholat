import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'screens/main_shell.dart';
import 'theme/app_theme.dart';
import 'services/admob_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  try {
    await initializeDateFormatting('id_ID', null);
    Intl.defaultLocale = 'id_ID';
  } catch (error, stack) {
    debugPrint('Inisialisasi locale gagal: $error');
    debugPrintStack(stackTrace: stack);
  }

  // Inisialisasi layanan background
  unawaited(_initializeServices());
  
  runApp(const NurQalbuApp());
}

Future<void> _initializeServices() async {
  await AdMobService.initialize();
}

class NurQalbuApp extends StatefulWidget {
  const NurQalbuApp({super.key});

  @override
  State<NurQalbuApp> createState() => _NurQalbuAppState();
}

class _NurQalbuAppState extends State<NurQalbuApp> {
  ThemeMode _themeMode = ThemeMode.system;

  void _toggleTheme() {
    setState(() {
      _themeMode = _themeMode == ThemeMode.dark 
          ? ThemeMode.light 
          : ThemeMode.dark;
    });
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
      theme: AppTheme.lightTheme, // Pastikan ini ada di app_theme.dart
      darkTheme: AppTheme.darkTheme, // Pastikan ini ada di app_theme.dart
      themeMode: _themeMode,
      home: MainShell(onToggleTheme: _toggleTheme),
    );
  }
}
