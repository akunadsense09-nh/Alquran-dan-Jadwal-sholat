import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:intl/intl.dart';
import '../services/admob_service.dart';
import '../services/prayer_service.dart';
import '../services/prefs_service.dart';
import '../theme/app_theme.dart';
// Pastikan path ini sesuai dengan lokasi file quran_reader_screen.dart Anda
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

  @override
  void initState() {
    super.initState();
    _loadData();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _updateCountdown());
    _initBanner();
  }

  Future<void> _initBanner() async {
    // Tunggu sebentar agar AdMob siap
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
      
      // Menggunakan HijriCalendar dari package hijri jika tersedia, 
      // atau sesuaikan dengan HijriService Anda
      final hijriDate = DateTime.now().add(Duration(days: corr)); 
      // Catatan: Sesuaikan baris di atas dengan implementasi HijriService.getToday() Anda
      
      final times = PrayerService.calculate(
        lat: loc.lat,
        lng: loc.lng,
        madhab: hanafi ? Madhab.hanafi : Madhab.shafi,
      );

      if (!mounted) return;
      setState(() {
        _city = loc.city;
        _lastRead = lastRead;
        // Format tanggal hijriyah sesuai kebutuhan
        _hijriText = '${hijriDate.day} ${_getMonthName(hijriDate.month)} ${hijriDate.year} H'; 
      });
      _updateCountdown(times);
    } catch (e) {
      debugPrint('Error loading home data: $e');
    }
  }

  String _getMonthName(int month) {
    const months = [
      '', 'Muharram', 'Safar', 'Rabiul Awal', 'Rabiul Akhir', 
      'Jumadil Awal', 'Jumadil Akhir', 'Rajab', 'Sya\'ban', 
      'Ramadhan', 'Syawal', 'Dzulqa\'dah', 'Dzulhijjah'
    ];
    return months[month];
  }

  void _updateCountdown([PrayerTimes? times]) {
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
      case Prayer.fajr: return 'Subuh';
      case Prayer.sunrise: return 'Terbit';
      case Prayer.dhuhr: return 'Dzuhur';
      case Prayer.asr: return 'Ashar';
      case Prayer.maghrib: return 'Maghrib';
      case Prayer.isha: return 'Isya';
      default: return 'Subuh';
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
                  colors: [AppTheme.darkGreen, AppTheme.green],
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
                  Text(
                    'Menuju $_nextPrayerName',
                    style: const TextStyle(color: Colors.white, fontSize: 15),
                  ),
                  Text(
                    _countdown,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$_hijriText  •  $masehi',
                    style: const TextStyle(color: Color(0xFFFDE68A), fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                leading: const Icon(Icons.bookmark, color: AppTheme.green),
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
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _QuickButton(
                    icon: Icons.menu_book,
                    label: 'Al-Quran',
                    onTap: () => widget.onNavigate(1),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickButton(
                    icon: Icons.access_time_filled,
                    label: 'Jadwal Sholat',
                    onTap: () => widget.onNavigate(2),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickButton(
                    icon: Icons.calendar_month,
                    label: 'Hijriyah',
                    onTap: () => widget.onNavigate(3),
                  ),
                ),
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
  
  const _QuickButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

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
          border: Border.all(color: AppTheme.gold.withValues(alpha: 0.35)),
        ),
        child: Column(
          children: [
            Icon(icon, color: AppTheme.green),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
