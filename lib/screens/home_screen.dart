
import 'dart:async';
import 'dart:ui' as ui;

import 'package:adhan_dart/adhan_dart.dart';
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
  String _city = 'Memuat...';
  String _hijriText = '';

  ({int surah, int ayah})? _lastRead;

  BannerAd? _bannerAd;
  Timer? _ticker;

  String _countdown = '--:--:--';
  String _nextPrayerName = '-';

  PrayerTimes? _prayerTimes;

  bool _loading = true;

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
    try {
      // Tunggu sampai AdMob siap.
      for (var i = 0; i < 15 && !AdMobService.ready; i++) {
        await Future<void>.delayed(
          const Duration(milliseconds: 500),
        );

        if (!mounted) return;
      }

      if (!mounted || !AdMobService.ready) return;

      final ad = AdMobService.createBannerAd();

      if (!mounted) {
        ad?.dispose();
        return;
      }

      if (ad != null) {
        setState(() {
          _bannerAd = ad;
        });
      }
    } catch (e) {
      debugPrint('AdMob Banner Error: $e');
    }
  }

  // ==========================================
  // LOAD DATA
  // ==========================================

  Future<void> _loadData() async {
    try {
      final loc = await PrefsService.location();
      final correction = await PrefsService.hijriCorrection();
      final hanafi = await PrefsService.hanafi();
      final lastRead = await PrefsService.lastRead();

      final hijri = HijriService.getToday(
        correctionDays: correction,
      );

      final times = PrayerService.calculate(
        lat: loc.lat,
        lng: loc.lng,
        madhab: hanafi ? Madhab.hanafi : Madhab.shafi,
      );

      if (!mounted) return;

      setState(() {
        _city = loc.city;
        _lastRead = lastRead;

        _hijriText =
            '${hijri.hDay} ${hijri.longMonthName} ${hijri.hYear} H';

        _prayerTimes = times;
        _loading = false;
      });

      _updateCountdown();
    } catch (e, stackTrace) {
      debugPrint('HomeScreen load error: $e');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      setState(() {
        _city = 'Lokasi tidak tersedia';
        _hijriText = 'Tanggal Hijriah tidak tersedia';
        _loading = false;
      });
    }
  }

  // ==========================================
  // COUNTDOWN JADWAL SHOLAT
  // ==========================================

  void _updateCountdown() {
    final times = _prayerTimes;

    if (times == null || !mounted) return;

    final now = DateTime.now();

    final nextPrayer = times.nextPrayer();

    DateTime? target = times.timeForPrayer(nextPrayer);

    String prayerName = _prayerLabel(nextPrayer);

    // Setelah Isya, hitung menuju Subuh besok.
    if (target == null || nextPrayer == Prayer.none) {
      target = DateTime(
        times.fajr.year,
        times.fajr.month,
        times.fajr.day + 1,
        times.fajr.hour,
        times.fajr.minute,
        times.fajr.second,
      );

      prayerName = 'Subuh';
    }

    var difference = target.difference(now);

    if (difference.isNegative) {
      difference = Duration.zero;
    }

    final hours = difference.inHours
        .toString()
        .padLeft(2, '0');

    final minutes = (difference.inMinutes % 60)
        .toString()
        .padLeft(2, '0');

    final seconds = (difference.inSeconds % 60)
        .toString()
        .padLeft(2, '0');

    setState(() {
      _nextPrayerName = prayerName;
      _countdown = '$hours:$minutes:$seconds';
    });
  }

  String _prayerLabel(Prayer prayer) {
    switch (prayer) {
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

  // ==========================================
  // DISPOSE
  // ==========================================

  @override
  void dispose() {
    _ticker?.cancel();
    _bannerAd?.dispose();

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

                  child: AdWidget(
                    ad: _bannerAd!,
                  ),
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

              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
