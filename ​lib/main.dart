import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'screens/hijri_screen.dart';
import 'screens/home_screen.dart';
import 'screens/more_screen.dart';
import 'screens/prayer_screen.dart';
import 'screens/quran_screen.dart';

class AppConstants {
  static const String appName = 'Nur Qalbu';
  static const String packageName = 'id.nurqalbu.app';

  static const String bannerAdUnitId = String.fromEnvironment(
    'ADMOB_BANNER_ID',
    defaultValue: 'ca-app-pub-3940256099942544/6300978111',
  );
  static const String interstitialAdUnitId = String.fromEnvironment(
    'ADMOB_INTERSTITIAL_ID',
    defaultValue: 'ca-app-pub-3940256099942544/1033173712',
  );

  static const double defaultLat = -6.2088;
  static const double defaultLng = 106.8456;
  static const String defaultCity = 'Jakarta, Indonesia';
}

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

class AdMobService {
  static InterstitialAd? _interstitialAd;
  static DateTime? _lastInterstitialShown;

  static Future<void> initialize() async {
    await MobileAds.instance.initialize();
    loadInterstitial();
  }

  static BannerAd createBannerAd() {
    return BannerAd(
      adUnitId: AppConstants.bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdFailedToLoad: (ad, error) => ad.dispose(),
      ),
    )..load();
  }

  static void loadInterstitial() {
    InterstitialAd.load(
      adUnitId: AppConstants.interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _interstitialAd = ad,
        onAdFailedToLoad: (error) => _interstitialAd = null,
      ),
    );
  }

  static void showInterstitialIfAllowed() {
    final now = DateTime.now();
    if (_lastInterstitialShown != null &&
        now.difference(_lastInterstitialShown!).inMinutes < 3) {
      return;
    }
    if (_interstitialAd != null) {
      _interstitialAd!.show();
      _lastInterstitialShown = now;
      _interstitialAd = null;
      loadInterstitial();
    }
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);
  await AdMobService.initialize();
  runApp(const NurQalbuApp());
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
      _themeMode =
          _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: _themeMode,
      home: _MainShell(onToggleTheme: _toggleTheme),
    );
  }
}

class _MainShell extends StatefulWidget {
  final VoidCallback onToggleTheme;
  const _MainShell({required this.onToggleTheme});

  @override
  State<_MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<_MainShell> {
  int _currentIndex = 0;

  late final List<Widget> _pages = [
    HomeScreen(onNavigate: (i) => setState(() => _currentIndex = i)),
    const QuranScreen(),
    const PrayerScreen(),
    const HijriScreen(),
    MoreScreen(onToggleTheme: widget.onToggleTheme),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'Al-Quran',
          ),
          NavigationDestination(
            icon: Icon(Icons.access_time_outlined),
            selectedIcon: Icon(Icons.access_time_filled),
            label: 'Sholat',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Hijriyah',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view_rounded),
            label: 'Lainnya',
          ),
        ],
      ),
    );
  }
}
