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
  static const appName = 'Nur Qalbu';
  static const defaultLat = -6.2088;
  static const defaultLng = 106.8456;
  static const defaultCity = 'Jakarta, Indonesia';

  // ID di bawah adalah ID TEST RESMI Google. Ganti melalui --dart-define
  // setelah akun AdMob dan unit iklan produksi sudah tersedia.
  static const bannerAdUnitId = String.fromEnvironment(
    'ADMOB_BANNER_ID',
    defaultValue: 'ca-app-pub-3940256099942544/6300978111',
  );
  static const interstitialAdUnitId = String.fromEnvironment(
    'ADMOB_INTERSTITIAL_ID',
    defaultValue: 'ca-app-pub-3940256099942544/1033173712',
  );
}

class AppTheme {
  AppTheme._();
  static const green = Color(0xFF047857);
  static const darkGreen = Color(0xFF064E3B);
  static const cream = Color(0xFFFAF7F2);
  static const gold = Color(0xFFC9A227);

  static ThemeData make(bool dark) => ThemeData(
        useMaterial3: true,
        brightness: dark ? Brightness.dark : Brightness.light,
        colorScheme: ColorScheme.fromSeed(
          seedColor: green,
          brightness: dark ? Brightness.dark : Brightness.light,
          primary: dark ? const Color(0xFF10B981) : green,
          secondary: gold,
        ),
        scaffoldBackgroundColor:
            dark ? const Color(0xFF0F1715) : cream,
        appBarTheme: AppBarTheme(
          backgroundColor: dark ? const Color(0xFF182420) : green,
          foregroundColor: Colors.white,
          centerTitle: true,
        ),
        cardTheme: CardThemeData(
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
}

class AdMobService {
  AdMobService._();
  static bool ready = false;
  static InterstitialAd? _interstitial;
  static DateTime? _lastShown;

  static Future<void> initialize() async {
    try {
      await MobileAds.instance.initialize();
      ready = true;
      loadInterstitial();
    } catch (e, st) {
      ready = false;
      debugPrint('AdMob initialization gagal: $e');
      debugPrintStack(stackTrace: st);
    }
  }

  static BannerAd? createBannerAd() {
    if (!ready) return null;
    final ad = BannerAd(
      adUnitId: AppConstants.bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdFailedToLoad: (ad, error) {
          debugPrint('Banner gagal: $error');
          ad.dispose();
        },
      ),
    );
    unawaited(ad.load());
    return ad;
  }

  static void loadInterstitial() {
    if (!ready) return;
    InterstitialAd.load(
      adUnitId: AppConstants.interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitial?.dispose();
          _interstitial = ad;
        },
        onAdFailedToLoad: (error) {
          debugPrint('Interstitial gagal: $error');
          _interstitial = null;
        },
      ),
    );
  }

  static void showInterstitialIfAllowed() {
    final now = DateTime.now();
    if (_lastShown != null &&
        now.difference(_lastShown!).inMinutes < 3) {
      return;
    }
    final ad = _interstitial;
    if (ad == null) return;
    _interstitial = null;
    _lastShown = now;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        loadInterstitial();
      },
      onAdFailedToShowFullScreenContent: (a, error) {
        debugPrint('Interstitial gagal ditampilkan: $error');
        a.dispose();
        loadInterstitial();
      },
    );
    ad.show();
  }

  static void dispose() {
    _interstitial?.dispose();
    _interstitial = null;
  }
}

class PrayerService {
  PrayerService._();

  static PrayerTimes calculate({
    required double lat,
    required double lng,
    Madhab madhab = Madhab.shafi,
    DateTime? date,
  }) {
    final params = CalculationMethod.singapore.getParameters()
      ..fajrAngle = 20
      ..ishaAngle = 18
      ..madhab = madhab;
    return PrayerTimes(
      Coordinates(lat, lng),
      DateComponents.from(date ?? DateTime.now()),
      params,
    );
  }

  static DateTime imsak(PrayerTimes times) =>
      times.fajr.subtract(const Duration(minutes: 10));
}

class PrefsService {
  PrefsService._();
  static Future<SharedPreferences> get prefs =>
      SharedPreferences.getInstance();

  static Future<({double lat, double lng, String city})> location() async {
    final x = await prefs;
    return (
      lat: x.getDouble('lat') ?? AppConstants.defaultLat,
      lng: x.getDouble('lng') ?? AppConstants.defaultLng,
      city: x.getString('city') ?? AppConstants.defaultCity,
    );
  }

  static Future<void> saveLocation(
    double lat,
    double lng,
    String city,
  ) async {
    final x = await prefs;
    await x.setDouble('lat', lat);
    await x.setDouble('lng', lng);
    await x.setString('city', city);
  }

  static Future<int> hijriCorrection() async =>
      (await prefs).getInt('hijri_correction') ?? 0;
  static Future<void> setHijriCorrection(int value) async =>
      (await prefs).setInt(
        'hijri_correction',
        value.clamp(-1, 1).toInt(),
      );

  static Future<bool> hanafi() async =>
      (await prefs).getBool('madhab_hanafi') ?? false;
  static Future<void> setHanafi(bool value) async =>
      (await prefs).setBool('madhab_hanafi', value);

  static Future<double> arabicSize() async =>
      (await prefs).getDouble('arabic_font_size') ?? 28;
  static Future<void> setArabicSize(double value) async =>
      (await prefs).setDouble('arabic_font_size', value);

  static Future<double> translationSize() async =>
      (await prefs).getDouble('translation_font_size') ?? 15;
  static Future<void> setTranslationSize(double value) async =>
      (await prefs).setDouble('translation_font_size', value);

  static Future<({int surah, int ayah})?> lastRead() async {
    final x = await prefs;
    final s = x.getInt('last_surah');
    final a = x.getInt('last_ayah');
    return s == null || a == null ? null : (surah: s, ayah: a);
  }

  static Future<void> setLastRead(int surah, int ayah) async {
    final x = await prefs;
    await x.setInt('last_surah', surah);
    await x.setInt('last_ayah', ayah);
  }
}

class Surah {
  final int number;
  final int count;
  final String arabic;
  final String latin;
  final String translation;
  final String revelation;

  const Surah(
    this.number,
    this.arabic,
    this.latin,
    this.translation,
    this.count,
    this.revelation,
  );
}

class Ayah {
  final int id;
  final int surah;
  final int number;
  final int juz;
  final String arabic;
  final String translation;

  const Ayah(
    this.id,
    this.surah,
    this.number,
    this.juz,
    this.arabic,
    this.translation,
  );

  factory Ayah.fromMap(Map<String, Object?> map) => Ayah(
        (map['id'] as num?)?.toInt() ?? 0,
        (map['surah_number'] as num?)?.toInt() ?? 0,
        (map['ayah_number'] as num?)?.toInt() ?? 0,
        (map['juz'] as num?)?.toInt() ?? 1,
        map['text_arabic'] as String? ?? '',
        map['translation_id'] as String? ?? '',
      );
}

class QuranDatabase {
  QuranDatabase._();
  static Database? _database;
  static Future<Database>? _opening;

  static Future<Database> get db async {
    if (_database != null) return _database!;
    _opening ??= _open();
    try {
      _database = await _opening!;
      return _database!;
    } finally {
      _opening = null;
    }
  }

  static Future<Database> _open() async {
    final directory = await getDatabasesPath();
    final database = await openDatabase(
      p.join(directory, 'nur_qalbu_quran.db'),
      version: 1,
      onCreate: (db, version) async {
        await _createTables(db);
      },
    );

    // Seed juga dijalankan bila database pernah terbentuk tetapi kosong
    // akibat proses impor sebelumnya gagal.
    final count = Sqflite.firstIntValue(
          await database.rawQuery('SELECT COUNT(*) FROM surahs'),
        ) ??
        0;
    if (count == 0) {
      await seed(database);
    }
    return database;
  }

  static Future<void> _createTables(Database db) async {
    await db.execute(
      'CREATE TABLE IF NOT EXISTS surahs('
      'number INTEGER PRIMARY KEY, name_arabic TEXT NOT NULL, '
      'name_latin TEXT NOT NULL, translation_id TEXT NOT NULL, '
      'ayah_count INTEGER NOT NULL, revelation_type TEXT NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS ayahs('
      'id INTEGER PRIMARY KEY AUTOINCREMENT, '
      'surah_number INTEGER NOT NULL, ayah_number INTEGER NOT NULL, '
      'juz INTEGER NOT NULL, text_arabic TEXT NOT NULL, '
      'translation_id TEXT NOT NULL, '
      'UNIQUE(surah_number, ayah_number))',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_ayahs_surah '
      'ON ayahs(surah_number, ayah_number)',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS bookmarks('
      'id INTEGER PRIMARY KEY AUTOINCREMENT, '
      'surah_number INTEGER NOT NULL, ayah_number INTEGER NOT NULL, '
      'UNIQUE(surah_number, ayah_number))',
    );
  }

  static Future<void> seed(Database database) async {
    final raw = await rootBundle.loadString('assets/data/quran_id.json');
    final decoded = jsonDecode(raw);
    if (decoded is! List) {
      throw const FormatException(
        'Format assets/data/quran_id.json harus berupa List.',
      );
    }

    await database.transaction((txn) async {
      final batch = txn.batch();
      for (final item in decoded) {
        if (item is! Map) continue;
        final number = (item['number'] as num?)?.toInt() ?? 0;
        if (number < 1 || number > 114) continue;
        final ayahs = item['ayahs'] is List
            ? item['ayahs'] as List
            : const <dynamic>[];

        batch.insert(
          'surahs',
          {
            'number': number,
            'name_arabic': item['nameArabic']?.toString() ?? '',
            'name_latin': item['nameLatin']?.toString() ?? '',
            'translation_id': item['translationId']?.toString() ?? '',
            'ayah_count':
                (item['ayahCount'] as num?)?.toInt() ?? ayahs.length,
            'revelation_type': item['revelationType']?.toString() ?? '',
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );

        for (final ayah in ayahs) {
          if (ayah is! Map) continue;
          final ayahNumber = (ayah['ayah'] as num?)?.toInt() ?? 0;
          if (ayahNumber < 1) continue;
          batch.insert(
            'ayahs',
            {
              'surah_number': number,
              'ayah_number': ayahNumber,
              'juz': (ayah['juz'] as num?)?.toInt() ?? 1,
              'text_arabic': ayah['ar']?.toString() ?? '',
              'translation_id': ayah['id']?.toString() ?? '',
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }
      await batch.commit(noResult: true);
    });

    final surahCount = Sqflite.firstIntValue(
          await database.rawQuery('SELECT COUNT(*) FROM surahs'),
        ) ??
        0;
    final ayahCount = Sqflite.firstIntValue(
          await database.rawQuery('SELECT COUNT(*) FROM ayahs'),
        ) ??
        0;
    if (surahCount == 0 || ayahCount == 0) {
      throw StateError(
        'Impor Al-Quran tidak lengkap. Periksa isi quran_id.json.',
      );
    }
  }

  static Future<List<Surah>> surahs() async {
    final rows = await (await db).query('surahs', orderBy: 'number');
    return rows
        .map(
          (row) => Surah(
            (row['number'] as num).toInt(),
            row['name_arabic'] as String? ?? '',
            row['name_latin'] as String? ?? '',
            row['translation_id'] as String? ?? '',
            (row['ayah_count'] as num?)?.toInt() ?? 0,
            row['revelation_type'] as String? ?? '',
          ),
        )
        .toList();
  }

  static Future<List<Ayah>> ayahs(int surah) async {
    final rows = await (await db).query(
      'ayahs',
      where: 'surah_number = ?',
      whereArgs: [surah],
      orderBy: 'ayah_number',
    );
    return rows.map(Ayah.fromMap).toList();
  }

  static Future<List<Ayah>> search(String query) async {
    final value = query.trim();
    if (value.isEmpty) return [];
    final pattern = '%$value%';
    final rows = await (await db).query(
      'ayahs',
      where: 'translation_id LIKE ? OR text_arabic LIKE ?',
      whereArgs: [pattern, pattern],
      orderBy: 'surah_number, ayah_number',
      limit: 50,
    );
    return rows.map(Ayah.fromMap).toList();
  }

  static Future<void> toggleBookmark(int surah, int ayah) async {
    final database = await db;
    final rows = await database.query(
      'bookmarks',
      where: 'surah_number = ? AND ayah_number = ?',
      whereArgs: [surah, ayah],
    );
    if (rows.isEmpty) {
      await database.insert(
        'bookmarks',
        {'surah_number': surah, 'ayah_number': ayah},
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    } else {
      await database.delete(
        'bookmarks',
        where: 'surah_number = ? AND ayah_number = ?',
        whereArgs: [surah, ayah],
      );
    }
  }

  static Future<Set<String>> bookmarks() async {
    final rows = await (await db).query('bookmarks');
    return rows
        .map((row) => '${row['surah_number']}:${row['ayah_number']}')
        .toSet();
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await initializeDateFormatting('id_ID', null);
    Intl.defaultLocale = 'id_ID';
  } catch (error, stack) {
    debugPrint('Inisialisasi locale gagal: $error');
    debugPrintStack(stackTrace: stack);
  }
  runApp(const NurQalbuApp());
  unawaited(_initializeServices());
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
  ThemeMode mode = ThemeMode.system;

  @override
  void dispose() {
    AdMobService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.make(false),
        darkTheme: AppTheme.make(true),
        themeMode: mode,
        home: _Shell(
          onTheme: () => setState(
            () => mode =
                mode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark,
          ),
        ),
      );
}

class _Shell extends StatefulWidget {
  final VoidCallback onTheme;
  const _Shell({required this.onTheme});

  @override
  State<_Shell> createState() => _ShellState();
}

class _ShellState extends State<_Shell> {
  int index = 0;
  late final List<Widget> pages = [
    _Home(onNavigate: (value) => setState(() => index = value)),
    const _Quran(),
    const _Prayer(),
    const _Hijri(),
    _More(onTheme: widget.onTheme),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
        body: IndexedStack(index: index, children: pages),
        bottomNavigationBar: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: (value) => setState(() => index = value),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              label: 'Beranda',
            ),
            NavigationDestination(
              icon: Icon(Icons.menu_book_outlined),
              label: 'Al-Quran',
            ),
            NavigationDestination(
              icon: Icon(Icons.access_time),
              label: 'Sholat',
            ),
            NavigationDestination(
              icon: Icon(Icons.calendar_month),
              label: 'Hijriyah',
            ),
            NavigationDestination(
              icon: Icon(Icons.grid_view),
              label: 'Lainnya',
            ),
          ],
        ),
      );
}

class _Home extends StatefulWidget {
  final ValueChanged<int> onNavigate;
  const _Home({required this.onNavigate});

  @override
  State<_Home> createState() => _HomeState();
}

class _HomeState extends State<_Home> {
  String city = 'Memuat lokasi...';
  String hijri = '';
  String countdown = '--:--:--';
  String nextName = '-';
  PrayerTimes? times;
  ({int surah, int ayah})? last;
  BannerAd? banner;
  Timer? ticker;

  @override
  void initState() {
    super.initState();
    ticker = Timer.periodic(
      const Duration(seconds: 1),
      (_) => updateClock(),
    );
    load();
    _loadBanner();
  }

  Future<void> _loadBanner() async {
    for (var i = 0; i < 15 && !AdMobService.ready; i++) {
      await Future<void>.delayed(const Duration(seconds: 1));
      if (!mounted) return;
    }
    if (!mounted) return;
    final ad = AdMobService.createBannerAd();
    if (!mounted) {
      ad?.dispose();
      return;
    }
    setState(() => banner = ad);
  }

  @override
  void dispose() {
    ticker?.cancel();
    banner?.dispose();
    super.dispose();
  }

  Future<void> load() async {
    try {
      final location = await PrefsService.location();
      final correction = await PrefsService.hijriCorrection();
      final hanafi = await PrefsService.hanafi();
      final hijriDate = HijriCalendar.fromDate(
        DateTime.now().add(Duration(days: correction)),
      );
      final prayerTimes = PrayerService.calculate(
        lat: location.lat,
        lng: location.lng,
        madhab: hanafi ? Madhab.hanafi : Madhab.shafi,
      );
      final lastRead = await PrefsService.lastRead();
      if (!mounted) return;
      setState(() {
        city = location.city;
        hijri =
            '${hijriDate.hDay} ${hijriDate.longMonthName} ${hijriDate.hYear} H';
        times = prayerTimes;
        last = lastRead;
      });
      updateClock();
    } catch (error, stack) {
      debugPrint('Home load gagal: $error');
      debugPrintStack(stackTrace: stack);
    }
  }

  String prayerName(Prayer prayer) => switch (prayer) {
        Prayer.fajr => 'Subuh',
        Prayer.sunrise => 'Terbit',
        Prayer.dhuhr => 'Dzuhur',
        Prayer.asr => 'Ashar',
        Prayer.maghrib => 'Maghrib',
        Prayer.isha => 'Isya',
        _ => 'Subuh',
      };

  void updateClock() {
    final prayerTimes = times;
    if (prayerTimes == null || !mounted) return;
    final next = prayerTimes.nextPrayer();
    DateTime? target = prayerTimes.timeForPrayer(next);
    var name = prayerName(next);
    if (target == null) {
      target = prayerTimes.fajr.add(const Duration(days: 1));
      name = 'Subuh';
    }
    final difference = target.difference(DateTime.now());
    final safe = difference.isNegative ? Duration.zero : difference;
    final value =
        '${safe.inHours.toString().padLeft(2, '0')}:'
        '${(safe.inMinutes % 60).toString().padLeft(2, '0')}:'
        '${(safe.inSeconds % 60).toString().padLeft(2, '0')}';
    if (countdown != value || nextName != name) {
      setState(() {
        nextName = name;
        countdown = value;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Nur Qalbu')),
        body: RefreshIndicator(
          onRefresh: load,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppTheme.darkGreen, AppTheme.green],
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(city,
                        style: const TextStyle(color: Colors.white70)),
                    const SizedBox(height: 10),
                    Text('Menuju $nextName',
                        style: const TextStyle(color: Colors.white)),
                    Text(
                      countdown,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 34,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$hijri • ${DateFormat('EEEE, d MMMM y', 'id_ID').format(DateTime.now())}',
                      style: const TextStyle(
                        color: Color(0xFFFDE68A),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Card(
                child: ListTile(
                  leading:
                      const Icon(Icons.bookmark, color: AppTheme.green),
                  title: const Text('Terakhir Dibaca'),
                  subtitle: Text(
                    last == null
                        ? 'Belum ada penanda ayat'
                        : 'Surat ${last!.surah}, Ayat ${last!.ayah}',
                  ),
                  onTap: () {
                    final saved = last;
                    if (saved == null) {
                      widget.onNavigate(1);
                      return;
                    }
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => _Reader(
                          surah: saved.surah,
                          title: 'Surat ${saved.surah}',
                          initialAyah: saved.ayah,
                        ),
                      ),
                    ).then((_) => load());
                  },
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _Quick(
                      icon: Icons.menu_book,
                      label: 'Al-Quran',
                      onTap: () => widget.onNavigate(1),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _Quick(
                      icon: Icons.access_time,
                      label: 'Jadwal Sholat',
                      onTap: () => widget.onNavigate(2),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _Quick(
                      icon: Icons.calendar_month,
                      label: 'Hijriyah',
                      onTap: () => widget.onNavigate(3),
                    ),
                  ),
                ],
              ),
              if (banner != null) ...[
                const SizedBox(height: 20),
                Center(
                  child: SizedBox(
                    width: banner!.size.width.toDouble(),
                    height: banner!.size.height.toDouble(),
                    child: AdWidget(ad: banner!),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
}

class _Quick extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _Quick({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 5),
          decoration: BoxDecoration(
            color: Theme.of(context).cardTheme.color,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppTheme.gold.withValues(alpha: .35),
            ),
          ),
          child: Column(
            children: [
              Icon(icon, color: AppTheme.green),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
}

class _Quran extends StatefulWidget {
  const _Quran();

  @override
  State<_Quran> createState() => _QuranState();
}

class _QuranState extends State<_Quran> {
  List<Surah> all = [];
  List<Surah> filtered = [];
  List<Ayah> foundAyahs = [];
  bool loading = true;
  String query = '';
  String? error;
  int _searchRequest = 0;

  @override
  void initState() {
    super.initState();
    loadSurahs();
  }

  Future<void> loadSurahs() async {
    try {
      final data = await QuranDatabase.surahs();
      if (!mounted) return;
      setState(() {
        all = data;
        filtered = data;
        loading = false;
        error = null;
      });
    } catch (exception) {
      if (!mounted) return;
      setState(() {
        loading = false;
        error = 'Database Al-Quran gagal dibaca: $exception';
      });
    }
  }

  Future<void> search(String value) async {
    query = value.trim();
    final request = ++_searchRequest;
    if (query.isEmpty) {
      if (!mounted) return;
      setState(() {
        filtered = all;
        foundAyahs = [];
      });
      return;
    }
    final normalized = query.toLowerCase();
    final surahs = all
        .where(
          (surah) =>
              surah.latin.toLowerCase().contains(normalized) ||
              surah.translation.toLowerCase().contains(normalized) ||
              surah.number.toString() == query,
        )
        .toList();
    try {
      final ayahs = await QuranDatabase.search(query);
      if (!mounted || request != _searchRequest) return;
      setState(() {
        filtered = surahs;
        foundAyahs = ayahs;
      });
    } catch (exception) {
      debugPrint('Pencarian Al-Quran gagal: $exception');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Al-Quran Offline')),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                onChanged: search,
                decoration: InputDecoration(
                  hintText: 'Cari surat, nomor, atau terjemahan ayat...',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            Expanded(
              child: loading
                  ? const Center(child: CircularProgressIndicator())
                  : error != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Text(
                              error!,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      : all.isEmpty
                          ? const Center(
                              child: Padding(
                                padding: EdgeInsets.all(20),
                                child: Text(
                                  'Database kosong. Pastikan '
                                  'assets/data/quran_id.json terdaftar '
                                  'di pubspec.yaml.',
                                ),
                              ),
                            )
                          : ListView(
                              children: [
                                ...filtered.map(
                                  (surah) => ListTile(
                                    leading: CircleAvatar(
                                      child: Text('${surah.number}'),
                                    ),
                                    title: Text(
                                      surah.latin,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    subtitle: Text(
                                      '${surah.translation} • '
                                      '${surah.count} ayat • '
                                      '${surah.revelation}',
                                    ),
                                    trailing: Text(
                                      surah.arabic,
                                      style: const TextStyle(fontSize: 20),
                                    ),
                                    onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => _Reader(
                                          surah: surah.number,
                                          title: surah.latin,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                if (query.isNotEmpty &&
                                    foundAyahs.isNotEmpty) ...[
                                  const Divider(),
                                  const Padding(
                                    padding: EdgeInsets.all(12),
                                    child: Text(
                                      'Kecocokan Ayat',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  ...foundAyahs.map(
                                    (ayah) => ListTile(
                                      title: Text(
                                        'Surat ${ayah.surah}:${ayah.number} '
                                        '• Juz ${ayah.juz}',
                                      ),
                                      subtitle: Text(ayah.translation),
                                      onTap: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => _Reader(
                                            surah: ayah.surah,
                                            title: 'Surat ${ayah.surah}',
                                            initialAyah: ayah.number,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
            ),
          ],
        ),
      );
}

class _Reader extends StatefulWidget {
  final int surah;
  final String title;
  final int? initialAyah;

  const _Reader({
    required this.surah,
    required this.title,
    this.initialAyah,
  });

  @override
  State<_Reader> createState() => _ReaderState();
}

class _ReaderState extends State<_Reader> {
  late int surah;
  late String title;
  List<Ayah> ayahs = [];
  Set<String> saved = {};
  double arabicSize = 28;
  double translationSize = 15;
  bool loading = true;
  String? error;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    surah = widget.surah;
    title = widget.title;
    load();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> load() async {
    if (mounted) {
      setState(() {
        loading = true;
        error = null;
      });
    }
    try {
      final loadedAyahs = await QuranDatabase.ayahs(surah);
      final bookmarks = await QuranDatabase.bookmarks();
      final ar = await PrefsService.arabicSize();
      final tr = await PrefsService.translationSize();
      if (!mounted) return;
      setState(() {
        ayahs = loadedAyahs;
        saved = bookmarks;
        arabicSize = ar;
        translationSize = tr;
        loading = false;
      });
    } catch (exception) {
      if (!mounted) return;
      setState(() {
        loading = false;
        error = 'Gagal memuat ayat: $exception';
      });
    }
  }

  Future<void> toggle(Ayah ayah) async {
    await QuranDatabase.toggleBookmark(surah, ayah.number);
    final bookmarks = await QuranDatabase.bookmarks();
    if (mounted) setState(() => saved = bookmarks);
  }

  Future<void> changeArabicSize() async {
    final value = arabicSize >= 40 ? 24.0 : arabicSize + 4;
    await PrefsService.setArabicSize(value);
    if (mounted) setState(() => arabicSize = value);
  }

  Future<void> changeTranslationSize() async {
    final value = translationSize >= 21 ? 13.0 : translationSize + 2;
    await PrefsService.setTranslationSize(value);
    if (mounted) setState(() => translationSize = value);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text('$title ($surah)'),
          actions: [
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'arabic') {
                  changeArabicSize();
                } else {
                  changeTranslationSize();
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'arabic',
                  child: Text('Ubah ukuran Arab'),
                ),
                PopupMenuItem(
                  value: 'translation',
                  child: Text('Ubah ukuran terjemahan'),
                ),
              ],
            ),
          ],
        ),
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : error != null
                ? Center(child: Text(error!))
                : Column(
                    children: [
                      Expanded(
                        child: ayahs.isEmpty
                            ? const Center(
                                child: Text('Ayat surat ini belum tersedia.'),
                              )
                            : ListView.separated(
                                controller: _scrollController,
                                padding: const EdgeInsets.all(16),
                                itemCount: ayahs.length,
                                separatorBuilder: (_, __) =>
                                    const Divider(height: 24),
                                itemBuilder: (context, index) {
                                  final ayah = ayahs[index];
                                  final key = '$surah:${ayah.number}';
                                  return Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration:
                                        widget.initialAyah == ayah.number
                                            ? BoxDecoration(
                                                color: AppTheme.green
                                                    .withValues(alpha: .08),
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              )
                                            : null,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              'Ayat ${ayah.number} • '
                                              'Juz ${ayah.juz}',
                                              style: const TextStyle(
                                                color: AppTheme.green,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                IconButton(
                                                  tooltip: 'Simpan penanda',
                                                  icon: Icon(
                                                    saved.contains(key)
                                                        ? Icons.bookmark
                                                        : Icons.bookmark_border,
                                                    color: AppTheme.gold,
                                                  ),
                                                  onPressed: () => toggle(ayah),
                                                ),
                                                IconButton(
                                                  tooltip: 'Jadikan terakhir dibaca',
                                                  icon: const Icon(
                                                    Icons.flag_outlined,
                                                  ),
                                                  onPressed: () async {
                                                    await PrefsService
                                                        .setLastRead(
                                                      surah,
                                                      ayah.number,
                                                    );
                                                    if (!context.mounted) {
                                                      return;
                                                    }
                                                    ScaffoldMessenger.of(
                                                      context,
                                                    ).showSnackBar(
                                                      SnackBar(
                                                        content: Text(
                                                          'Terakhir dibaca: '
                                                          'Surat $surah '
                                                          'Ayat ${ayah.number}',
                                                        ),
                                                      ),
                                                    );
                                                  },
                                                ),
                                                IconButton(
                                                  tooltip: 'Salin ayat',
                                                  icon: const Icon(Icons.copy),
                                                  onPressed: () {
                                                    Clipboard.setData(
                                                      ClipboardData(
                                                        text:
                                                            '${ayah.arabic}\n\n'
                                                            '${ayah.translation} '
                                                            '(QS $surah:${ayah.number})',
                                                      ),
                                                    );
                                                    ScaffoldMessenger.of(
                                                      context,
                                                    ).showSnackBar(
                                                      const SnackBar(
                                                        content:
                                                            Text('Ayat disalin'),
                                                      ),
                                                    );
                                                  },
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          ayah.arabic,
                                          textAlign: TextAlign.right,
                                          textDirection: ui.TextDirection.rtl,
                                          style: TextStyle(
                                            fontSize: arabicSize,
                                            height: 1.9,
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        Text(
                                          ayah.translation,
                                          style: TextStyle(
                                            fontSize: translationSize,
                                            height: 1.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            TextButton.icon(
                              onPressed: surah > 1
                                  ? () {
                                      setState(() {
                                        surah--;
                                        title = 'Surat $surah';
                                      });
                                      load();
                                    }
                                  : null,
                              icon: const Icon(Icons.chevron_left),
                              label: const Text('Sebelumnya'),
                            ),
                            TextButton.icon(
                              onPressed: surah < 114
                                  ? () {
                                      setState(() {
                                        surah++;
                                        title = 'Surat $surah';
                                      });
                                      load();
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

class _Prayer extends StatefulWidget {
  const _Prayer();

  @override
  State<_Prayer> createState() => _PrayerState();
}

class _PrayerState extends State<_Prayer> {
  String city = AppConstants.defaultCity;
  PrayerTimes? times;
  bool hanafi = false;
  bool gpsLoading = false;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadSaved();
  }

  Future<void> loadSaved() async {
    try {
      final location = await PrefsService.location();
      final useHanafi = await PrefsService.hanafi();
      final prayerTimes = PrayerService.calculate(
        lat: location.lat,
        lng: location.lng,
        madhab: useHanafi ? Madhab.hanafi : Madhab.shafi,
      );
      if (!mounted) return;
      setState(() {
        city = location.city;
        hanafi = useHanafi;
        times = prayerTimes;
        loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => loading = false);
      debugPrint('Prayer load gagal: $error');
    }
  }

  void message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value)),
    );
  }

  Future<void> updateGps() async {
    if (gpsLoading) return;
    setState(() => gpsLoading = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        message('GPS mati. Lokasi tersimpan tetap digunakan.');
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        message('Izin lokasi belum diberikan. Periksa pengaturan aplikasi.');
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 20),
        ),
      );

      var name =
          '${position.latitude.toStringAsFixed(3)}, '
          '${position.longitude.toStringAsFixed(3)}';
      try {
        final places = await placemarkFromCoordinates(
          position.latitude,
          position.longitude,
        );
        if (places.isNotEmpty) {
          final place = places.first;
          name = place.locality ??
              place.subAdministrativeArea ??
              place.administrativeArea ??
              name;
          if (place.country?.isNotEmpty == true) {
            name = '$name, ${place.country}';
          }
        }
      } catch (error) {
        debugPrint('Geocoding tidak tersedia: $error');
      }

      await PrefsService.saveLocation(
        position.latitude,
        position.longitude,
        name,
      );
      await loadSaved();
      message('Lokasi berhasil diperbarui: $name');
    } on TimeoutException {
      message('GPS terlalu lama merespons. Coba lagi.');
    } catch (error) {
      message('Gagal mengambil lokasi: $error');
    } finally {
      if (mounted) setState(() => gpsLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final formatter = DateFormat('HH:mm');
    final prayerTimes = times;
    final rows = prayerTimes == null
        ? <({String name, String time})>[]
        : [
            (
              name: 'Imsak',
              time: formatter.format(PrayerService.imsak(prayerTimes)),
            ),
            (name: 'Subuh', time: formatter.format(prayerTimes.fajr)),
            (name: 'Terbit', time: formatter.format(prayerTimes.sunrise)),
            (name: 'Dzuhur', time: formatter.format(prayerTimes.dhuhr)),
            (name: 'Ashar', time: formatter.format(prayerTimes.asr)),
            (name: 'Maghrib', time: formatter.format(prayerTimes.maghrib)),
            (name: 'Isya', time: formatter.format(prayerTimes.isha)),
          ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Jadwal Sholat'),
        actions: [
          IconButton(
            tooltip: 'Gunakan lokasi GPS',
            icon: gpsLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.my_location),
            onPressed: gpsLoading ? null : updateGps,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.place, color: AppTheme.green),
              title: Text(
                city,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: const Text(
                'Metode Singapura • Subuh 20° • Isya 18°',
              ),
              trailing: Switch(
                value: hanafi,
                onChanged: (value) async {
                  await PrefsService.setHanafi(value);
                  await loadSaved();
                },
              ),
            ),
          ),
          if (loading || prayerTimes == null)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
          ...rows.map(
            (row) => Card(
              child: ListTile(
                title: Text(
                  row.name,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                trailing: Text(
                  row.time,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.green,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Hijri extends StatefulWidget {
  const _Hijri();

  @override
  State<_Hijri> createState() => _HijriState();
}

class _HijriState extends State<_Hijri> {
  int correction = 0;

  @override
  void initState() {
    super.initState();
    PrefsService.hijriCorrection().then((value) {
      if (mounted) setState(() => correction = value);
    });
  }

  @override
  Widget build(BuildContext context) {
    final hijri = HijriCalendar.fromDate(
      DateTime.now().add(Duration(days: correction)),
    );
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
                  const Text(
                    'Hari Ini',
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${hijri.hDay} ${hijri.longMonthName} '
                    '${hijri.hYear} H',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.green,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text('Koreksi Tanggal (Offline)'),
                  const SizedBox(height: 8),
                  SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(value: -1, label: Text('-1 Hari')),
                      ButtonSegment(value: 0, label: Text('0 Hari')),
                      ButtonSegment(value: 1, label: Text('+1 Hari')),
                    ],
                    selected: {correction},
                    onSelectionChanged: (values) async {
                      final value = values.first;
                      await PrefsService.setHijriCorrection(value);
                      if (mounted) setState(() => correction = value);
                    },
                  ),
                ],
              ),
            ),
          ),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(14),
              child: Text(
                'Catatan: Kalender menggunakan perhitungan lokal. '
                'Penetapan resmi awal bulan dapat berbeda sesuai '
                'rukyatul hilal dan keputusan pemerintah.',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _More extends StatelessWidget {
  final VoidCallback onTheme;
  const _More({required this.onTheme});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Lainnya')),
        body: ListView(
          children: [
            ListTile(
              leading:
                  const Icon(Icons.fingerprint, color: AppTheme.green),
              title: const Text('Tasbih Digital'),
              subtitle: const Text('Penghitung dzikir'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const _Tasbih()),
              ),
            ),
            ListTile(
              leading:
                  const Icon(Icons.brightness_6, color: AppTheme.green),
              title: const Text('Mode Terang / Gelap'),
              onTap: onTheme,
            ),
            ListTile(
              leading: const Icon(Icons.share, color: AppTheme.green),
              title: const Text('Bagikan Aplikasi'),
              onTap: () => Share.share(
                'Coba aplikasi Nur Qalbu – Al-Quran dan Jadwal Sholat.',
              ),
            ),
            const ListTile(
              leading:
                  Icon(Icons.privacy_tip_outlined, color: AppTheme.green),
              title: Text('Kebijakan Privasi'),
              subtitle: Text(
                'Lokasi digunakan untuk menghitung jadwal sholat. '
                'Pengaturan dan penanda ayat disimpan di perangkat.',
              ),
            ),
            const ListTile(
              leading: Icon(Icons.info_outline, color: AppTheme.green),
              title: Text('Tentang Nur Qalbu'),
              subtitle: Text(
                'Aplikasi Al-Quran offline, jadwal sholat, '
                'dan kalender Hijriyah.',
              ),
            ),
          ],
        ),
      );
}

class _Tasbih extends StatefulWidget {
  const _Tasbih();

  @override
  State<_Tasbih> createState() => _TasbihState();
}

class _TasbihState extends State<_Tasbih> {
  int count = 0;
  int target = 33;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Tasbih Digital'),
          actions: [
            IconButton(
              tooltip: 'Atur ulang hitungan',
              icon: const Icon(Icons.refresh),
              onPressed: () => setState(() => count = 0),
            ),
          ],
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
                selected: {target},
                onSelectionChanged: (values) => setState(() {
                  target = values.first;
                  count = 0;
                }),
              ),
              const SizedBox(height: 36),
              InkWell(
                customBorder: const CircleBorder(),
                onTap: () => setState(() {
                  if (count < 999999) count++;
                }),
                child: Container(
                  width: 190,
                  height: 190,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTheme.green,
                    border: Border.all(color: AppTheme.gold, width: 4),
                  ),
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$count',
                        style: const TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        'Target: $target',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (count >= target)
                const Text(
                  'Target tercapai',
                  style: TextStyle(
                    color: AppTheme.green,
                    fontWeight: FontWeight.bold,
                  ),
                ),
            ],
          ),
        ),
      );
}
