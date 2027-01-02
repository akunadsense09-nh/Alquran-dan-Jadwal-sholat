
import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:intl/intl.dart';

import '../services/admob_service.dart';
import '../services/hijri_service.dart';
import '../services/prayer_service.dart';
import '../services/prefs_service.dart';
import '../theme/app_theme.dart';
import 'quran_reader_screen.dart';

class HomeScreen extends StatefulWidget {
  final ValueChanged<int> onNavigate;

  const HomeScreen({
    super.key,
    required this.onNavigate,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _city = 'Memuat lokasi...';
  String _hijriText = 'Memuat tanggal Hijriah...';

  ({int surah, int ayah})? _lastRead;

  JadwalSholat? _prayerTimes;

  BannerAd? _bannerAd;
  Timer? _ticker;

  String _countdown = '--:--:--';
  String _nextPrayerName = 'Memuat...';

  bool _loading = true;
  bool _bannerLoading = false;

  @override
  void initState() {
    super.initState();

    _loadData();

    _ticker = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _updateCountdown(),
    );

    _initBanner();
  }

  // ==========================================
  // ADMOB BANNER
  // ==========================================

  Future<void> _initBanner() async {
    if (_bannerLoading || _bannerAd != null) return;

    _bannerLoading = true;

    try {
      final ad = AdMobService.createBannerAd();

      if (!mounted) {
        ad.dispose();
        return;
      }

      setState(() {
        _bannerAd = ad;
      });
    } catch (e, stackTrace) {
      debugPrint('AdMob Banner Error: $e');
      debugPrintStack(stackTrace: stackTrace);
    } finally {
      _bannerLoading = false;
    }
  }

  // ==========================================
  // LOAD DATA
  // ==========================================

  Future<void> _loadData() async {
    if (mounted) {
      setState(() {
        _loading = true;
      });
    }

    try {
      final loc = await PrefsService.getLocation();
      final correction = await PrefsService.getHijriCorrection();
      final hanafi = await PrefsService.isHanafiMadhab();
      final lastRead = await PrefsService.getLastRead();

      final adjustedDate = DateTime.now().add(
        Duration(days: correction),
      );

      final hijri = HijriService.fromGregorian(adjustedDate);

      final times = PrayerService.getPrayerTimes(
        latitude: loc.lat,
        longitude: loc.lng,
        madhab: hanafi ? Madhab.hanafi : Madhab.shafi,
      );

      if (!mounted) return;

      setState(() {
        _city = loc.city;
        _lastRead = lastRead;

        _hijriText =
            '${hijri.hDay} ${hijri.getLongMonthName()} ${hijri.hYear} H';

        _prayerTimes = times;
        _loading = false;
      });

      _updateCountdown();
    } catch (e, stackTrace) {
      debugPrint('HomeScreen load error: $e');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      setState(() {
        _city = 'Lokasi belum tersedia';
        _hijriText = 'Tanggal Hijriah tidak tersedia';
        _loading = false;
        _nextPrayerName = 'Jadwal belum tersedia';
        _countdown = '--:--:--';
      });
    }
  }

  // ==========================================
  // COUNTDOWN JADWAL SHOLAT
  // ==========================================

  void _updateCountdown() {
    if (!mounted) return;

    final times = _prayerTimes;

    if (times == null) return;

    final now = DateTime.now();

    final prayerList = <MapEntry<String, DateTime>>[
      MapEntry('Subuh', times.fajr),
      MapEntry('Dzuhur', times.dhuhr),
      MapEntry('Ashar', times.asr),
      MapEntry('Maghrib', times.maghrib),
      MapEntry('Isya', times.isha),
    ];

    MapEntry<String, DateTime>? nextPrayer;

    for (final prayer in prayerList) {
      if (prayer.value.isAfter(now)) {
        nextPrayer = prayer;
        break;
      }
    }

    // Jika seluruh jadwal hari ini sudah lewat,
    // hitung menuju waktu Subuh hari berikutnya.
    if (nextPrayer == null) {
      final tomorrow = now.add(const Duration(days: 1));

      try {
        final loc = _getCurrentLocationSync();

        final tomorrowTimes = PrayerService.getPrayerTimes(
          latitude: loc.lat,
          longitude: loc.lng,
          date: tomorrow,
          madhab: _currentMadhab,
        );

        nextPrayer = MapEntry('Subuh', tomorrowTimes.fajr);
      } catch (e) {
        debugPrint('Tomorrow prayer calculation error: $e');

        final tomorrowFajr = DateTime(
          now.year,
          now.month,
          now.day + 1,
          times.fajr.hour,
          times.fajr.minute,
        );

        nextPrayer = MapEntry('Subuh', tomorrowFajr);
      }
    }

    var difference = nextPrayer.value.difference(now);

    if (difference.isNegative) {
      difference = Duration.zero;
    }

    final hours = difference.inHours.toString().padLeft(2, '0');

    final minutes = (difference.inMinutes % 60)
        .toString()
        .padLeft(2, '0');

    final seconds = (difference.inSeconds % 60)
        .toString()
        .padLeft(2, '0');

    final newCountdown = '$hours:$minutes:$seconds';

    if (_countdown != newCountdown ||
        _nextPrayerName != nextPrayer.key) {
      setState(() {
        _nextPrayerName = nextPrayer!.key;
        _countdown = newCountdown;
      });
    }
  }

  // ==========================================
  // LOCATION AND MADHAB CACHE
  // ==========================================

  ({double lat, double lng}) _getCurrentLocationSync() {
    // Prayer countdown uses the location already loaded.
    // These values are updated when _loadData completes.
    return (
      lat: _cachedLatitude,
      lng: _cachedLongitude,
    );
  }

  double _cachedLatitude = -6.2088;
  double _cachedLongitude = 106.8456;

  Madhab _currentMadhab = Madhab.shafi;

  // ==========================================
  // DISPOSE
  // ==========================================

  @override
  void dispose() {
    _ticker?.cancel();
    _bannerAd?.dispose();
    _bannerAd = null;

    super.dispose();
  }

  // ==========================================
  // BUILD
  // ==========================================

  @override
  Widget build(BuildContext context) {
    final masehi = DateFormat(
      'EEEE, d MMMM y',
      'id_ID',
    ).format(DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nur Qalbu'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _loading ? null : _loadData,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            _buildHeaderCard(masehi),

            const SizedBox(height: 16),

            _buildLastReadCard(),

            const SizedBox(height: 16),

            _buildQuickActions(),

            if (_bannerAd != null) ...[
              const SizedBox(height: 24),
              Center(
                child: SizedBox(
                  width: _bannerAd!.size.width.toDouble(),
                  height: _bannerAd!.size.height.toDouble(),
                  child: AdWidget(ad: _bannerAd!),
                ),
              ),
            ],

            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // HEADER CARD
  // ==========================================

  Widget _buildHeaderCard(String masehi) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            AppTheme.darkGreen,
            AppTheme.green,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppTheme.green.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.location_on,
                color: Colors.white70,
                size: 16,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  _city,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (_loading)
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                ),
            ],
          ),

          const SizedBox(height: 12),

          Text(
            'Menuju $_nextPrayerName',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),

          const SizedBox(height: 4),

          Text(
            _countdown,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 36,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.5,
              fontFeatures: [
                ui.FontFeature.tabularFigures(),
              ],
            ),
          ),

          const SizedBox(height: 12),

          Text(
            '$_hijriText  •  $masehi',
            style: const TextStyle(
              color: Color(0xFFFDE68A),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // TERAKHIR DIBACA
  // ==========================================

  Widget _buildLastReadCard() {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 8,
        ),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppTheme.green.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.bookmark,
            color: AppTheme.green,
          ),
        ),
        title: const Text(
          'Terakhir Dibaca',
          style: TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          _lastRead != null
              ? 'Surat ${_lastRead!.surah}, Ayat ${_lastRead!.ayah}'
              : 'Belum ada penanda ayat',
          style: const TextStyle(
            color: Colors.grey,
          ),
        ),
        trailing: const Icon(
          Icons.chevron_right,
          color: Colors.grey,
        ),
        onTap: () {
          final lastRead = _lastRead;

          if (lastRead != null) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => QuranReaderScreen(
                  surahNumber: lastRead.surah,
                  surahTitle: 'Surat ${lastRead.surah}',
                  initialAyah: lastRead.ayah,
                ),
              ),
            ).then((_) {
              if (mounted) {
                _loadData();
              }
            });
          } else {
            widget.onNavigate(1);
          }
        },
      ),
    );
  }

  // ==========================================
  // QUICK ACTIONS
  // ==========================================

  Widget _buildQuickActions() {
    return Row(
      children: [
        Expanded(
          child: _QuickButton(
            icon: Icons.menu_book,
            label: 'Al-Quran',
            onTap: () => widget.onNavigate(1),
          ),
        ),

        const SizedBox(width: 12),

        Expanded(
          child: _QuickButton(
            icon: Icons.access_time_filled,
            label: 'Jadwal Sholat',
            onTap: () => widget.onNavigate(2),
          ),
        ),

        const SizedBox(width: 12),

        Expanded(
          child: _QuickButton(
            icon: Icons.calendar_month,
            label: 'Hijriyah',
            onTap: () => widget.onNavigate(3),
          ),
        ),
      ],
    );
  }
}

// ==========================================
// QUICK BUTTON WIDGET
// ==========================================

class _QuickButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Ink(
        padding: const EdgeInsets.symmetric(
          vertical: 16,
          horizontal: 8,
        ),
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color ??
              Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppTheme.green.withValues(alpha: 0.2),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: AppTheme.green,
              size: 28,
            ),

            const SizedBox(height: 8),

            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
