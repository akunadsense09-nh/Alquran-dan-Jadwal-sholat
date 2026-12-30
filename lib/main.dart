import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

class AppConstants {
  AppConstants._();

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
  AppTheme._();

  static const Color emerald = Color(0xFF047857);
  static const Color emeraldDark = Color(0xFF064E3B);
  static const Color softCream = Color(0xFFFAF7F2);
  static const Color goldAccent = Color(0xFFC9A227);
  static const Color darkBg = Color(0xFF0F1715);
  static const Color darkSurface = Color(0xFF182420);

  static final ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: ColorScheme.fromSeed(
      seedColor: emerald,
      brightness: Brightness.light,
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

  static final ThemeData darkTheme = ThemeData(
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
  AdMobService._();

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
    final ad = _interstitialAd;
    if (ad != null) {
      ad.show();
      _lastInterstitialShown = now;
      _interstitialAd = null;
      loadInterstitial();
    }
  }
}

class PrayerService {
  PrayerService._();

  static PrayerTimes getPrayerTimes({
    required double latitude,
    required double longitude,
    DateTime? date,
    Madhab madhab = Madhab.shafi,
  }) {
    final coordinates = Coordinates(latitude, longitude);
    final params = CalculationMethod.singapore.getParameters();
    params.fajrAngle = 20.0;
    params.ishaAngle = 18.0;
    params.madhab = madhab;

    final targetDate = DateComponents.from(date ?? DateTime.now());
    return PrayerTimes(coordinates, targetDate, params);
  }

  static DateTime getImsakTime(PrayerTimes times) {
    return times.fajr.subtract(const Duration(minutes: 10));
  }
}

class HijriService {
  HijriService._();

  static HijriCalendar getToday({int correctionDays = 0}) {
    final adjusted = DateTime.now().add(Duration(days: correctionDays));
    return HijriCalendar.fromDate(adjusted);
  }
}

class PrefsService {
  PrefsService._();

  static const _kLat = 'lat';
  static const _kLng = 'lng';
  static const _kCity = 'city';
  static const _kHijriCorr = 'hijri_correction';
  static const _kArabicSize = 'arabic_font_size';
  static const _kTransSize = 'translation_font_size';
  static const _kLastSurah = 'last_surah';
  static const _kLastAyah = 'last_ayah';
  static const _kMadhabHanafi = 'madhab_hanafi';

  static Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  static Future<({double lat, double lng, String city})> getLocation() async {
    final prefs = await _prefs;
    return (
      lat: prefs.getDouble(_kLat) ?? AppConstants.defaultLat,
      lng: prefs.getDouble(_kLng) ?? AppConstants.defaultLng,
      city: prefs.getString(_kCity) ?? AppConstants.defaultCity,
    );
  }

  static Future<void> setLocation(double lat, double lng, String city) async {
    final prefs = await _prefs;
    await prefs.setDouble(_kLat, lat);
    await prefs.setDouble(_kLng, lng);
    await prefs.setString(_kCity, city);
  }

  static Future<int> getHijriCorrection() async =>
      (await _prefs).getInt(_kHijriCorr) ?? 0;

  static Future<void> setHijriCorrection(int value) async =>
      (await _prefs).setInt(_kHijriCorr, value.clamp(-1, 1));

  static Future<double> getArabicFontSize() async =>
      (await _prefs).getDouble(_kArabicSize) ?? 28.0;

  static Future<void> setArabicFontSize(double size) async =>
      (await _prefs).setDouble(_kArabicSize, size);

  static Future<double> getTranslationFontSize() async =>
      (await _prefs).getDouble(_kTransSize) ?? 15.0;

  static Future<({int surah, int ayah})?> getLastRead() async {
    final prefs = await _prefs;
    final s = prefs.getInt(_kLastSurah);
    final a = prefs.getInt(_kLastAyah);
    if (s == null || a == null) return null;
    return (surah: s, ayah: a);
  }

  static Future<void> setLastRead(int surah, int ayah) async {
    final prefs = await _prefs;
    await prefs.setInt(_kLastSurah, surah);
    await prefs.setInt(_kLastAyah, ayah);
  }

  static Future<bool> isHanafiMadhab() async =>
      (await _prefs).getBool(_kMadhabHanafi) ?? false;

  static Future<void> setHanafiMadhab(bool value) async =>
      (await _prefs).setBool(_kMadhabHanafi, value);
}

class SurahModel {
  final int number;
  final String nameArabic;
  final String nameLatin;
  final String translationId;
  final int ayahCount;
  final String revelationType;

  const SurahModel({
    required this.number,
    required this.nameArabic,
    required this.nameLatin,
    required this.translationId,
    required this.ayahCount,
    required this.revelationType,
  });
}

class AyahModel {
  final int id;
  final int surahNumber;
  final int ayahNumber;
  final int juz;
  final String textArabic;
  final String translationId;

  const AyahModel({
    required this.id,
    required this.surahNumber,
    required this.ayahNumber,
    required this.juz,
    required this.textArabic,
    required this.translationId,
  });

  factory AyahModel.fromMap(Map<String, dynamic> map) {
    return AyahModel(
      id: (map['id'] as num?)?.toInt() ?? 0,
      surahNumber: (map['surah_number'] as num?)?.toInt() ?? 0,
      ayahNumber: (map['ayah_number'] as num?)?.toInt() ?? 0,
      juz: (map['juz'] as num?)?.toInt() ?? 1,
      textArabic: map['text_arabic'] as String? ?? '',
      translationId: map['translation_id'] as String? ?? '',
    );
  }
}

class QuranDatabase {
  QuranDatabase._();

  static Database? _db;

  static Future<Database> get database async {
    final existing = _db;
    if (existing != null) return existing;
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, 'nur_qalbu_quran.db');

    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE surahs (
            number INTEGER PRIMARY KEY,
            name_arabic TEXT NOT NULL,
            name_latin TEXT NOT NULL,
            translation_id TEXT NOT NULL,
            ayah_count INTEGER NOT NULL,
            revelation_type TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE ayahs (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            surah_number INTEGER NOT NULL,
            ayah_number INTEGER NOT NULL,
            juz INTEGER NOT NULL,
            text_arabic TEXT NOT NULL,
            translation_id TEXT NOT NULL
          )
        ''');
        await db.execute(
          'CREATE INDEX idx_ayahs_surah ON ayahs (surah_number, ayah_number)',
        );
        await db.execute('''
          CREATE TABLE bookmarks (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            surah_number INTEGER NOT NULL,
            ayah_number INTEGER NOT NULL,
            UNIQUE(surah_number, ayah_number)
          )
        ''');
        await _seedFromAsset(db);
      },
    );
    return _db!;
  }

  static Future<void> _seedFromAsset(Database db) async {
    try {
      final raw = await rootBundle.loadString('assets/data/quran_id.json');
      final decoded = jsonDecode(raw);
      if (decoded is! List<dynamic>) return;

      final batch = db.batch();
      for (final item in decoded) {
        if (item is! Map<String, dynamic>) continue;
        final surahNum = (item['number'] as num?)?.toInt() ?? 0;
        if (surahNum <= 0) continue;

        final ayahs = (item['ayahs'] as List<dynamic>? ?? const []);
        batch.insert(
          'surahs',
          {
            'number': surahNum,
            'name_arabic': item['nameArabic'] as String? ?? '',
            'name_latin': item['nameLatin'] as String? ?? '',
            'translation_id': item['translationId'] as String? ?? '',
            'ayah_count': (item['ayahCount'] as num?)?.toInt() ?? ayahs.length,
            'revelation_type': item['revelationType'] as String? ?? '',
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        for (final entry in ayahs) {
          if (entry is! Map<String, dynamic>) continue;
          batch.insert('ayahs', {
            'surah_number': surahNum,
            'ayah_number': (entry['ayah'] as num?)?.toInt() ?? 0,
            'juz': (entry['juz'] as num?)?.toInt() ?? 1,
            'text_arabic': entry['ar'] as String? ?? '',
            'translation_id': entry['id'] as String? ?? '',
          });
        }
      }
      await batch.commit(noResult: true);
    } catch (_) {}
  }

  static Future<List<SurahModel>> getAllSurahs() async {
    final db = await database;
    final rows = await db.query('surahs', orderBy: 'number ASC');
    return rows
        .map(
          (r) => SurahModel(
            number: (r['number'] as num?)?.toInt() ?? 0,
            nameArabic: r['name_arabic'] as String? ?? '',
            nameLatin: r['name_latin'] as String? ?? '',
            translationId: r['translation_id'] as String? ?? '',
            ayahCount: (r['ayah_count'] as num?)?.toInt() ?? 0,
            revelationType: r['revelation_type'] as String? ?? '',
          ),
        )
        .toList();
  }

  static Future<List<AyahModel>> getAyahsBySurah(int surahNumber) async {
    final db = await database;
    final rows = await db.query(
      'ayahs',
      where: 'surah_number = ?',
      whereArgs: [surahNumber],
      orderBy: 'ayah_number ASC',
    );
    return rows.map(AyahModel.fromMap).toList();
  }

  static Future<List<AyahModel>> searchAyahs(String query) async {
    final db = await database;
    final q = '%${query.trim()}%';
    final rows = await db.query(
      'ayahs',
      where: 'translation_id LIKE ? OR text_arabic LIKE ?',
      whereArgs: [q, q],
      limit: 50,
    );
    return rows.map(AyahModel.fromMap).toList();
  }

  static Future<void> toggleBookmark(int surahNumber, int ayahNumber) async {
    final db = await database;
    final existing = await db.query(
      'bookmarks',
      where: 'surah_number = ? AND ayah_number = ?',
      whereArgs: [surahNumber, ayahNumber],
    );
    if (existing.isNotEmpty) {
      await db.delete(
        'bookmarks',
        where: 'surah_number = ? AND ayah_number = ?',
        whereArgs: [surahNumber, ayahNumber],
      );
    } else {
      await db.insert('bookmarks', {
        'surah_number': surahNumber,
        'ayah_number': ayahNumber,
      });
    }
  }

  static Future<Set<String>> getBookmarkKeys() async {
    final db = await database;
    final rows = await db.query('bookmarks');
    return rows
        .map((r) => '${r['surah_number']}:${r['ayah_number']}')
        .toSet();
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
    _HomeScreen(onNavigate: (i) => setState(() => _currentIndex = i)),
    const _QuranScreen(),
    const _PrayerScreen(),
    const _HijriScreen(),
    _MoreScreen(onToggleTheme: widget.onToggleTheme),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Beranda'),
          NavigationDestination(icon: Icon(Icons.menu_book_outlined), selectedIcon: Icon(Icons.menu_book), label: 'Al-Quran'),
          NavigationDestination(icon: Icon(Icons.access_time_outlined), selectedIcon: Icon(Icons.access_time_filled), label: 'Sholat'),
          NavigationDestination(icon: Icon(Icons.calendar_month_outlined), selectedIcon: Icon(Icons.calendar_month), label: 'Hijriyah'),
          NavigationDestination(icon: Icon(Icons.grid_view_outlined), selectedIcon: Icon(Icons.grid_view_rounded), label: 'Lainnya'),
        ],
      ),
    );
  }
}

class _HomeScreen extends StatefulWidget {
  final ValueChanged<int> onNavigate;
  const _HomeScreen({required this.onNavigate});

  @override
  State<_HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<_HomeScreen> {
  String _city = 'Memuat...';
  PrayerTimes? _times;
  String _hijriText = '';
  ({int surah, int ayah})? _lastRead;
  BannerAd? _bannerAd;
  Timer? _ticker;
  String _countdown = '--:--:--';
  String _nextPrayerName = '-';

  @override
  void initState() {
    super.initState();
    _bannerAd = AdMobService.createBannerAd();
    _loadData();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _updateCountdown());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _bannerAd?.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final loc = await PrefsService.getLocation();
    final corr = await PrefsService.getHijriCorrection();
    final hanafi = await PrefsService.isHanafiMadhab();
    final lastRead = await PrefsService.getLastRead();
    final hijri = HijriService.getToday(correctionDays: corr);
    final times = PrayerService.getPrayerTimes(
      latitude: loc.lat,
      longitude: loc.lng,
      madhab: hanafi ? Madhab.hanafi : Madhab.shafi,
    );
    if (!mounted) return;
    setState(() {
      _city = loc.city;
      _times = times;
      _lastRead = lastRead;
      _hijriText = '${hijri.hDay} ${hijri.longMonthName} ${hijri.hYear} H';
    });
    _updateCountdown();
  }

  void _updateCountdown() {
    final times = _times;
    if (times == null) return;
    final now = DateTime.now();
    final next = times.nextPrayer();
    DateTime? target = times.timeForPrayer(next);
    String label = _prayerLabel(next);
    if (target == null || next == Prayer.none) {
      target = times.fajr.add(const Duration(days: 1));
      label = 'Subuh';
    }
    final diff = target.difference(now);
    final safe = diff.isNegative ? Duration.zero : diff;
    final hh = safe.inHours.toString().padLeft(2, '0');
    final mm = (safe.inMinutes % 60).toString().padLeft(2, '0');
    final ss = (safe.inSeconds % 60).toString().padLeft(2, '0');
    if (!mounted) return;
    setState(() {
      _nextPrayerName = label;
      _countdown = '$hh:$mm:$ss';
    });
  }

  String _prayerLabel(Prayer p) {
    switch (p) {
      case Prayer.fajr:
        return 'Subuh';
      case Prayer.sunrise:
        return 'Terbit';
      case Prayer.dhuhr:
        return 'Dzuhur';
      case Prayer.asr:
        return 'Ashar';
      case Prayer.maghrib:
        return 'Maghrib';
      case Prayer.isha:
        return 'Isya';
      default:
        return 'Subuh';
    }
  }

  @override
  Widget build(BuildContext context) {
    final masehi = DateFormat('EEEE, d MMMM y', 'id_ID').format(DateTime.now());
    return Scaffold(
      appBar: AppBar(title: const Text('Nur Qalbu')),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.emeraldDark, AppTheme.emerald],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.location_on, color: Colors.white70, size: 16),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          _city,
                          style: const TextStyle(color: Colors.white70, fontSize: 13),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text('Menuju $_nextPrayerName', style: const TextStyle(color: Colors.white, fontSize: 15)),
                  Text(
                    _countdown,
                    style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.bold, letterSpacing: 1.5),
                  ),
                  const SizedBox(height: 8),
                  Text('$_hijriText  •  $masehi', style: const TextStyle(color: Color(0xFFFDE68A), fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                leading: const Icon(Icons.bookmark, color: AppTheme.emerald),
                title: const Text('Terakhir Dibaca'),
                subtitle: Text(
                  _lastRead != null
                      ? 'Surat ${_lastRead!.surah}, Ayat ${_lastRead!.ayah}'
                      : 'Belum ada penanda ayat',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  if (_lastRead != null) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => _QuranReaderScreen(
                          surahNumber: _lastRead!.surah,
                          surahTitle: 'Surat ${_lastRead!.surah}',
                          initialAyah: _lastRead!.ayah,
                        ),
                      ),
                    ).then((_) => _loadData());
                  } else {
                    widget.onNavigate(1);
                  }
                },
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _QuickButton(icon: Icons.menu_book, label: 'Al-Quran', onTap: () => widget.onNavigate(1))),
                const SizedBox(width: 10),
                Expanded(child: _QuickButton(icon: Icons.access_time_filled, label: 'Jadwal Sholat', onTap: () => widget.onNavigate(2))),
                const SizedBox(width: 10),
                Expanded(child: _QuickButton(icon: Icons.calendar_month, label: 'Hijriyah', onTap: () => widget.onNavigate(3))),
              ],
            ),
            if (_bannerAd != null) ...[
              const SizedBox(height: 20),
              Center(
                child: SizedBox(
                  width: _bannerAd!.size.width.toDouble(),
                  height: _bannerAd!.size.height.toDouble(),
                  child: AdWidget(ad: _bannerAd!),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _QuickButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _QuickButton({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Ink(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.goldAccent.withValues(alpha: 0.35)),
        ),
        child: Column(
          children: [
            Icon(icon, color: AppTheme.emerald),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

class _QuranScreen extends StatefulWidget {
  const _QuranScreen();

  @override
  State<_QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends State<_QuranScreen> {
  List<SurahModel> _surahs = [];
  List<SurahModel> _filtered = [];
  List<AyahModel> _searchAyahs = [];
  bool _loading = true;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _loadSurahs();
  }

  Future<void> _loadSurahs() async {
    final list = await QuranDatabase.getAllSurahs();
    if (!mounted) return;
    setState(() {
      _surahs = list;
      _filtered = list;
      _loading = false;
    });
  }

  Future<void> _onSearch(String value) async {
    final q = value.trim();
    setState(() => _query = q);
    if (q.isEmpty) {
      setState(() {
        _filtered = _surahs;
        _searchAyahs = [];
      });
      return;
    }
    final surahMatches = _surahs.where((s) {
      return s.nameLatin.toLowerCase().contains(q.toLowerCase()) ||
          s.translationId.toLowerCase().contains(q.toLowerCase()) ||
          s.number.toString() == q;
    }).toList();
    final ayahMatches = await QuranDatabase.searchAyahs(q);
    if (!mounted) return;
    setState(() {
      _filtered = surahMatches;
      _searchAyahs = ayahMatches;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Al-Quran Offline')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              onChanged: _onSearch,
              decoration: InputDecoration(
                hintText: 'Cari surat, nomor, atau terjemahan ayat...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _surahs.isEmpty
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            'Database belum terisi. Pastikan assets/data/quran_id.json tersedia lalu pasang ulang aplikasi.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    : ListView(
                        children: [
                          ..._filtered.map((s) => ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: AppTheme.emerald.withValues(alpha: 0.12),
                                  foregroundColor: AppTheme.emerald,
                                  child: Text('${s.number}'),
                                ),
                                title: Text(s.nameLatin, style: const TextStyle(fontWeight: FontWeight.bold)),
                                subtitle: Text('${s.translationId} • ${s.ayahCount} ayat • ${s.revelationType}'),
                                trailing: Text(s.nameArabic, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => _QuranReaderScreen(surahNumber: s.number, surahTitle: s.nameLatin),
                                  ),
                                ),
                              )),
                          if (_query.isNotEmpty && _searchAyahs.isNotEmpty) ...[
                            const Divider(),
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              child: Text('Kecocokan Ayat', style: TextStyle(fontWeight: FontWeight.bold)),
                            ),
                            ..._searchAyahs.map((a) => ListTile(
                                  title: Text('Surat ${a.surahNumber}:${a.ayahNumber} (Juz ${a.juz})'),
                                  subtitle: Text(a.translationId),
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => _QuranReaderScreen(
                                        surahNumber: a.surahNumber,
                                        surahTitle: 'Surat ${a.surahNumber}',
                                        initialAyah: a.ayahNumber,
                                      ),
                                    ),
                                  ),
                                )),
                          ],
                        ],
                      ),
          ),
        ],
      ),
    );
  }
}

class _QuranReaderScreen extends StatefulWidget {
  final int surahNumber;
  final String surahTitle;
  final int? initialAyah;

  const _QuranReaderScreen({required this.surahNumber, required this.surahTitle, this.initialAyah});

  @override
  State<_QuranReaderScreen> createState() => _QuranReaderScreenState();
}

class _QuranReaderScreenState extends State<_QuranReaderScreen> {
  late int _surahNumber;
  late String _surahTitle;
  List<AyahModel> _ayahs = [];
  Set<String> _bookmarks = {};
  double _arabicSize = 28;
  double _transSize = 15;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _surahNumber = widget.surahNumber;
    _surahTitle = widget.surahTitle;
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final ayahs = await QuranDatabase.getAyahsBySurah(_surahNumber);
    final bm = await QuranDatabase.getBookmarkKeys();
    final arSize = await PrefsService.getArabicFontSize();
    final trSize = await PrefsService.getTranslationFontSize();
    if (!mounted) return;
    setState(() {
      _ayahs = ayahs;
      _bookmarks = bm;
      _arabicSize = arSize;
      _transSize = trSize;
      _loading = false;
    });
  }

  Future<void> _toggleBookmark(AyahModel ayah) async {
    await QuranDatabase.toggleBookmark(_surahNumber, ayah.ayahNumber);
    final bm = await QuranDatabase.getBookmarkKeys();
    if (!mounted) return;
    setState(() => _bookmarks = bm);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('$_surahTitle ($_surahNumber)'),
        actions: [
          IconButton(
            icon: const Icon(Icons.format_size),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              final nextAr = _arabicSize >= 38 ? 24.0 : _arabicSize + 4.0;
              await PrefsService.setArabicFontSize(nextAr);
              if (!mounted) return;
              setState(() => _arabicSize = nextAr);
              messenger.showSnackBar(SnackBar(content: Text('Ukuran huruf Arab: ${nextAr.toInt()}pt')));
            },
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _ayahs.length,
                    separatorBuilder: (_, __) => const Divider(height: 24),
                    itemBuilder: (context, index) {
                      final a = _ayahs[index];
                      final key = '$_surahNumber:${a.ayahNumber}';
                      final isBookmarked = _bookmarks.contains(key);
                      final isHighlighted = widget.initialAyah == a.ayahNumber;
                      return Container(
                        padding: const EdgeInsets.all(10),
                        decoration: isHighlighted
                            ? BoxDecoration(color: AppTheme.emerald.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10))
                            : null,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Ayat ${a.ayahNumber} • Juz ${a.juz}', style: const TextStyle(fontSize: 12, color: AppTheme.emerald, fontWeight: FontWeight.w600)),
                                Row(
                                  children: [
                                    IconButton(
                                      icon: Icon(isBookmarked ? Icons.bookmark : Icons.bookmark_border, color: AppTheme.goldAccent),
                                      onPressed: () => _toggleBookmark(a),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.flag_outlined),
                                      onPressed: () async {
                                        final messenger = ScaffoldMessenger.of(context);
                                        await PrefsService.setLastRead(_surahNumber, a.ayahNumber);
                                        if (!mounted) return;
                                        messenger.showSnackBar(SnackBar(content: Text('Ditandai: Surat $_surahNumber Ayat ${a.ayahNumber}')));
                                      },
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.copy),
                                      onPressed: () {
                                        final messenger = ScaffoldMessenger.of(context);
                                        Clipboard.setData(ClipboardData(text: '${a.textArabic}\n\n${a.translationId} (QS $_surahNumber:${a.ayahNumber})'));
                                        messenger.showSnackBar(const SnackBar(content: Text('Ayat dan terjemahan disalin')));
                                      },
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(a.textArabic, textAlign: TextAlign.right, textDirection: ui.TextDirection.rtl, style: TextStyle(fontSize: _arabicSize, height: 1.9, fontWeight: FontWeight.w500)),
                            const SizedBox(height: 10),
                            Text(a.translationId, style: TextStyle(fontSize: _transSize, height: 1.5)),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  color: Theme.of(context).cardTheme.color,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton.icon(
                        onPressed: _surahNumber > 1
                            ? () {
                                setState(() {
                                  _surahNumber--;
                                  _surahTitle = 'Surat $_surahNumber';
                                });
                                _load();
                              }
                            : null,
                        icon: const Icon(Icons.chevron_left),
                        label: const Text('Sebelumnya'),
                      ),
                      TextButton.icon(
                        onPressed: _surahNumber < 114
                            ? () {
                                setState(() {
                                  _surahNumber++;
                                  _surahTitle = 'Surat $_surahNumber';
                                });
                                _load();
                              }
                            : null,
                        icon: const Icon(Icons.chevron_right),
                        label: const Text('Berikutnya'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _PrayerScreen extends StatefulWidget {
  const _PrayerScreen();

  @override
  State<_PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<_PrayerScreen> {
  String _city = 'Jakarta, Indonesia';
  PrayerTimes? _times;
  bool _hanafi = false;
  bool _loadingGps = false;

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    final loc = await PrefsService.getLocation();
    final hanafi = await PrefsService.isHanafiMadhab();
    final times = PrayerService.getPrayerTimes(
      latitude: loc.lat,
      longitude: loc.lng,
      madhab: hanafi ? Madhab.hanafi : Madhab.shafi,
    );
    if (!mounted) return;
    setState(() {
      _city = loc.city;
      _hanafi = hanafi;
      _times = times;
    });
  }

  Future<void> _updateFromGps() async {
    setState(() => _loadingGps = true);
    try {
      final messenger = ScaffoldMessenger.of(context);
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          messenger.showSnackBar(const SnackBar(content: Text('Layanan GPS mati. Menggunakan lokasi tersimpan.')));
        }
        return;
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      final granted = perm == LocationPermission.always || perm == LocationPermission.whileInUse;
      if (!granted) {
        if (mounted) {
          messenger.showSnackBar(const SnackBar(content: Text('Izin lokasi ditolak. Menggunakan lokasi tersimpan.')));
        }
        return;
      }
      final pos = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium));
      String cityName = '${pos.latitude.toStringAsFixed(2)}, ${pos.longitude.toStringAsFixed(2)}';
      try {
        final marks = await placemarkFromCoordinates(pos.latitude, pos.longitude);
        if (marks.isNotEmpty) {
          cityName = marks.first.locality ?? marks.first.subAdministrativeArea ?? cityName;
        }
      } catch (_) {}
      await PrefsService.setLocation(pos.latitude, pos.longitude, cityName);
      await _loadSaved();
    } finally {
      if (mounted) setState(() => _loadingGps = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('HH:mm');
    final times = _times;
    final rows = times == null
        ? <({String name, String time})>[]
        : [
            (name: 'Imsak', time: fmt.format(PrayerService.getImsakTime(times))),
            (name: 'Subuh', time: fmt.format(times.fajr)),
            (name: 'Terbit', time: fmt.format(times.sunrise)),
            (name: 'Dzuhur', time: fmt.format(times.dhuhr)),
            (name: 'Ashar', time: fmt.format(times.asr)),
            (name: 'Maghrib', time: fmt.format(times.maghrib)),
            (name: 'Isya', time: fmt.format(times.isha)),
          ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Jadwal Sholat'),
        actions: [
          IconButton(
            icon: _loadingGps
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.my_location),
            onPressed: _loadingGps ? null : _updateFromGps,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.place, color: AppTheme.emerald),
              title: Text(_city, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('Kemenag RI (Subuh 20° • Isya 18°)'),
              trailing: Switch(
                value: _hanafi,
                onChanged: (v) async {
                  await PrefsService.setHanafiMadhab(v);
                  await _loadSaved();
                },
              ),
            ),
          ),
          const SizedBox(height: 8),
          ...rows.map((r) => Card(
                child: ListTile(
                  title: Text(r.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                  trailing: Text(r.time, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.emerald)),
                ),
              )),
        ],
      ),
    );
  }
}

class _HijriScreen extends StatefulWidget {
  const _HijriScreen();

  @override
  State<_HijriScreen> createState() => _HijriScreenState();
}

class _HijriScreenState extends State<_HijriScreen> {
  int _correction = 0;

  @override
  void initState() {
    super.initState();
    _loadCorrection();
  }

  Future<void> _loadCorrection() async {
    final c = await PrefsService.getHijriCorrection();
    if (mounted) setState(() => _correction = c);
  }

  Future<void> _setCorrection(int value) async {
    await PrefsService.setHijriCorrection(value);
    setState(() => _correction = value);
  }

  @override
  Widget build(BuildContext context) {
    final h = HijriService.getToday(correctionDays: _correction);
    return Scaffold(
      appBar: AppBar(title: const Text('Kalender Hijriyah')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Text('Hari Ini', style: TextStyle(color: Colors.grey)),
                  const SizedBox(height: 6),
                  Text('${h.hDay} ${h.longMonthName} ${h.hYear} H', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.emerald)),
                  const SizedBox(height: 12),
                  const Text('Koreksi Tanggal (Offline)'),
                  const SizedBox(height: 8),
                  SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(value: -1, label: Text('-1 Hari')),
                      ButtonSegment(value: 0, label: Text('0 Hari')),
                      ButtonSegment(value: 1, label: Text('+1 Hari')),
                    ],
                    selected: {_correction},
                    onSelectionChanged: (s) => _setCorrection(s.first),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(14),
              child: Text(
                'Catatan: Perhitungan kalender menggunakan algoritma lokal. Penetapan resmi awal bulan dapat berbeda sesuai rukyatul hilal dan keputusan pemerintah.',
                style: TextStyle(fontSize: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MoreScreen extends StatelessWidget {
  final VoidCallback onToggleTheme;
  const _MoreScreen({required this.onToggleTheme});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lainnya')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.fingerprint, color: AppTheme.emerald),
            title: const Text('Tasbih Digital'),
            subtitle: const Text('Penghitung dzikir tanpa iklan'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const _TasbihScreen())),
          ),
          ListTile(
            leading: const Icon(Icons.brightness_6, color: AppTheme.emerald),
            title: const Text('Mode Terang / Gelap'),
            onTap: onToggleTheme,
          ),
          ListTile(
            leading: const Icon(Icons.share, color: AppTheme.emerald),
            title: const Text('Bagikan Aplikasi'),
            onTap: () => Share.share('Coba aplikasi Nur Qalbu – Al-Quran dan Jadwal Sholat Offline (id.nurqalbu.app)'),
          ),
          const ListTile(
            leading: Icon(Icons.privacy_tip_outlined, color: AppTheme.emerald),
            title: Text('Kebijakan Privasi'),
            subtitle: Text('Data ayat & jadwal disimpan lokal; lokasi hanya untuk waktu sholat.'),
          ),
          const ListTile(
            leading: Icon(Icons.info_outline, color: AppTheme.emerald),
            title: Text('Tentang Nur Qalbu'),
            subtitle: Text('Package: id.nurqalbu.app • Versi 1.0.0'),
          ),
        ],
      ),
    );
  }
}

class _TasbihScreen extends StatefulWidget {
  const _TasbihScreen();

  @override
  State<_TasbihScreen> createState() => _TasbihScreenState();
}

class _TasbihScreenState extends State<_TasbihScreen> {
  int _count = 0;
  int _target = 33;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tasbih Digital'),
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: () => setState(() => _count = 0))],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 33, label: Text('33')),
                ButtonSegment(value: 99, label: Text('99')),
                ButtonSegment(value: 100, label: Text('100')),
              ],
              selected: {_target},
              onSelectionChanged: (s) => setState(() => _target = s.first),
            ),
            const SizedBox(height: 36),
            InkWell(
              customBorder: const CircleBorder(),
              onTap: () => setState(() => _count++),
              child: Container(
                width: 190,
                height: 190,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppTheme.emerald,
                  border: Border.all(color: AppTheme.goldAccent, width: 4),
                ),
                alignment: Alignment.center,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('$_count', style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: Colors.white)),
                    Text('Target: $_target', style: const TextStyle(color: Colors.white70)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
