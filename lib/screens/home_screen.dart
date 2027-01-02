import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:intl/intl.dart';
import '../services/admob_service.dart';
import '../services/hijri_service.dart'; // Ditambahkan untuk tanggal hijriah yang akurat
import '../services/prayer_service.dart';
import '../services/prefs_service.dart';
import '../theme/app_theme.dart';
import 'quran_reader_screen.dart';

class HomeScreen extends StatefulWidget {
  final ValueChanged<int> onNavigate;
  const HomeScreen({super.key, required this.onNavigate});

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
  PrayerTimes? _prayerTimes; // Disimpan di state agar bisa diakses oleh Timer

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

  Future<void> _initBanner() async {
    // Tunggu sebentar agar AdMob siap (dicek setiap 500ms, max 7.5 detik)
    for (var i = 0; i < 15 && !AdMobService.ready; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;
    }

    if (!mounted) return;
    final ad = AdMobService.createBannerAd();
    if (!mounted) {
      ad?.dispose();
      return;
    }

    setState(() => _bannerAd = ad);
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _bannerAd?.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final loc = await PrefsService.location();
      final corr = await PrefsService.hijriCorrection();
      final hanafi = await PrefsService.hanafi();
      final lastRead = await PrefsService.lastRead();

      // PERBAIKAN: Gunakan HijriService agar tanggal & nama bulan Hijriah akurat
      final h = HijriService.getToday(correctionDays: corr);

      final times = PrayerService.calculate(
        lat: loc.lat,
        lng: loc.lng,
        madhab: hanafi ? Madhab.hanafi : Madhab.shafi,
      );

      if (!mounted) return;
      setState(() {
        _city = loc.city;
        _lastRead = lastRead;
        _hijriText = '${h.hDay} ${h.longMonthName} ${h.hYear} H';
        _prayerTimes = times; // Simpan untuk perhitungan countdown
      });

      // Panggil update countdown segera setelah data tersedia
      _updateCountdown();
    } catch (e) {
      debugPrint('Error loading home data: $e');
      if (mounted) {
        setState(() {
          _city = 'Lokasi tidak tersedia';
          _hijriText = '-';
        });
      }
    }
  }

  // PERBAIKAN: Tidak lagi membutuhkan parameter, mengambil dari state _prayerTimes
  void _updateCountdown() {
    final times = _prayerTimes;
    if (times == null) return; // Tunggu sampai _prayerTimes terisi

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

    if (mounted) {
      setState(() {
        _nextPrayerName = label;
        _countdown = '$hh:$mm:$ss';
      });
    }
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
      appBar: AppBar(title: const Text('Nur Qalbu'), centerTitle: true),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: ListView(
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

  // --- WIDGET BUILDERS ---

  Widget _buildHeaderCard(String masehi) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.darkGreen, AppTheme.green],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppTheme.green.withOpacity(0.3),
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
              // Mencegah angka bergeser kiri-kanan saat detik berubah
              fontFeatures: [FontFeature.tabularFigures()],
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

  Widget _buildLastReadCard() {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppTheme.green.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.bookmark, color: AppTheme.green),
        ),
        title: const Text(
          'Terakhir Dibaca',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          _lastRead != null
              ? 'Surat ${_lastRead!.surah}, Ayat ${_lastRead!.ayah}'
              : 'Belum ada penanda ayat',
          style: const TextStyle(color: Colors.grey),
        ),
        trailing: const Icon(Icons.chevron_right, color: Colors.grey),
        onTap: () {
          if (_lastRead != null) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => QuranReaderScreen(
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
    );
  }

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
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color ?? Colors.white,
          borderRadius: BorderRadius.circular(16),
          // Menggunakan withOpacity agar kompatibel dengan semua versi Flutter
          border: Border.all(color: AppTheme.green.withOpacity(0.2)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppTheme.green, size: 28),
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
