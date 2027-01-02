import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import '../services/prayer_service.dart';
import '../services/prefs_service.dart';
import '../theme/app_theme.dart';

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  String _city = 'Jakarta, Indonesia';
  PrayerTimes? _times;
  bool _hanafi = false;
  bool _loadingGps = false;
  bool _isLoading = true; // Tambahan: State untuk loading awal

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    setState(() => _isLoading = true);
    try {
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
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal memuat data: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _updateFromGps() async {
    setState(() => _loadingGps = true);
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Layanan GPS mati. Menggunakan lokasi tersimpan.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }

      if (perm == LocationPermission.deniedForever) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Izin lokasi ditolak permanen. Aktifkan di Pengaturan.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
        ),
      );

      String cityName =
          '${pos.latitude.toStringAsFixed(2)}, ${pos.longitude.toStringAsFixed(2)}';
      try {
        final marks = await placemarkFromCoordinates(
          pos.latitude,
          pos.longitude,
        );
        if (marks.isNotEmpty) {
          cityName =
              marks.first.locality ??
              marks.first.subAdministrativeArea ??
              marks.first.administrativeArea ??
              cityName;
        }
      } catch (e) {
        debugPrint('Geocoding gagal, menggunakan koordinat: $e');
        // Fallback tetap aman karena cityName sudah diisi koordinat di awal
      }

      await PrefsService.setLocation(pos.latitude, pos.longitude, cityName);
      await _loadSaved();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Lokasi berhasil diperbarui'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppTheme.emerald,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal mengambil lokasi: $e')));
      }
    } finally {
      if (mounted) setState(() => _loadingGps = false);
    }
  }

  // Helper untuk menemukan waktu sholat berikutnya agar bisa di-highlight
  String _getNextPrayerName(PrayerTimes times) {
    final now = DateTime.now();
    final prayers = [
      ('Subuh', times.fajr),
      ('Terbit', times.sunrise),
      ('Dzuhur', times.dhuhr),
      ('Ashar', times.asr),
      ('Maghrib', times.maghrib),
      ('Isya', times.isha),
    ];

    for (var p in prayers) {
      if (p.$2.isAfter(now)) return p.$1;
    }
    return 'Subuh'; // Jika sudah lewat Isya, berikutnya adalah Subuh
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final fmt = DateFormat('HH:mm');
    final times = _times!;
    final nextPrayer = _getNextPrayerName(times);

    final rows = [
      (
        name: 'Imsak',
        time: fmt.format(PrayerService.getImsakTime(times)),
        icon: Icons.nightlight_round,
      ),
      (name: 'Subuh', time: fmt.format(times.fajr), icon: Icons.brightness_2),
      (
        name: 'Terbit',
        time: fmt.format(times.sunrise),
        icon: Icons.wb_sunny_outlined,
      ),
      (name: 'Dzuhur', time: fmt.format(times.dhuhr), icon: Icons.sunny),
      (
        name: 'Ashar',
        time: fmt.format(times.asr),
        icon: Icons.partly_cloudy_day,
      ),
      (
        name: 'Maghrib',
        time: fmt.format(times.maghrib),
        icon: Icons.nights_stay,
      ),
      (name: 'Isya', time: fmt.format(times.isha), icon: Icons.nightlight),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Jadwal Sholat'),
        actions: [
          IconButton(
            icon: _loadingGps
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location_outlined),
            tooltip: 'Perbarui lokasi GPS',
            onPressed: _loadingGps ? null : _updateFromGps,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Kartu Lokasi & Pengaturan
          Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.place, color: AppTheme.emerald, size: 32),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _city,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Text(
                          'Kemenag RI (Subuh 20° • Isya 18°)',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    children: [
                      const Text('Hanafi', style: TextStyle(fontSize: 12)),
                      Switch(
                        value: _hanafi,
                        onChanged: (v) async {
                          await PrefsService.setHanafiMadhab(v);
                          await _loadSaved();
                        },
                        activeColor: AppTheme.emerald,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Kartu Daftar Jadwal Sholat (Unified Card)
          Card(
            elevation: 2,
            child: Column(
              children: rows.asMap().entries.map((entry) {
                final index = entry.key;
                final r = entry.value;
                final isNext = r.name == nextPrayer;

                return Column(
                  children: [
                    ListTile(
                      leading: Icon(
                        r.icon,
                        color: isNext ? AppTheme.emerald : Colors.grey,
                        size: 28,
                      ),
                      title: Text(
                        r.name,
                        style: TextStyle(
                          fontWeight: isNext
                              ? FontWeight.bold
                              : FontWeight.w600,
                          color: isNext ? AppTheme.emerald : null,
                        ),
                      ),
                      trailing: Text(
                        r.time,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: isNext
                              ? FontWeight.bold
                              : FontWeight.w600,
                          color: isNext ? AppTheme.emerald : AppTheme.emerald,
                        ),
                      ),
                      // Highlight background jika ini adalah sholat berikutnya
                      tileColor: isNext
                          ? AppTheme.emerald.withOpacity(0.08)
                          : null,
                      shape: isNext
                          ? RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            )
                          : null,
                    ),
                    if (index < rows.length - 1)
                      const Divider(height: 1, indent: 72), // Divider rapi
                  ],
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 16),
          Center(
            child: Text(
              'Waktu sholat berikutnya: $nextPrayer',
              style: TextStyle(
                color: Colors.grey.shade600,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
