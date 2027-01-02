
import 'dart:async';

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

  JadwalSholat? _times;

  bool _hanafi = false;
  bool _loadingGps = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  // ==========================================
  // LOAD JADWAL TERSIMPAN
  // ==========================================

  Future<void> _loadSaved() async {
    if (mounted) {
      setState(() => _isLoading = true);
    }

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
    } catch (e, stackTrace) {
      debugPrint('PrayerScreen load error: $e');
      debugPrintStack(stackTrace: stackTrace);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal memuat jadwal sholat: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // ==========================================
  // UPDATE GPS
  // ==========================================

  Future<void> _updateFromGps() async {
    if (_loadingGps) return;

    setState(() => _loadingGps = true);

    try {
      final serviceEnabled =
          await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        _showMessage(
          'Layanan GPS mati. Menggunakan lokasi tersimpan.',
        );
        return;
      }

      var permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        _showMessage('Izin lokasi belum diberikan.');
        return;
      }

      if (permission == LocationPermission.deniedForever) {
        _showMessage(
          'Izin lokasi ditolak permanen. Aktifkan melalui Pengaturan.',
        );
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 20),
        ),
      ).timeout(
        const Duration(seconds: 25),
      );

      String cityName =
          '${position.latitude.toStringAsFixed(3)}, '
          '${position.longitude.toStringAsFixed(3)}';

      // ==========================================
      // REVERSE GEOCODING
      // ==========================================

      try {
        final marks = await placemarkFromCoordinates(
          position.latitude,
          position.longitude,
        ).timeout(
          const Duration(seconds: 10),
        );

        if (marks.isNotEmpty) {
          final place = marks.first;

          cityName = place.locality ??
              place.subAdministrativeArea ??
              place.administrativeArea ??
              cityName;
        }
      } catch (e) {
        debugPrint('Geocoding gagal: $e');
      }

      // Simpan lokasi baru.
      await PrefsService.setLocation(
        position.latitude,
        position.longitude,
        cityName,
      );

      await _loadSaved();

      if (!mounted) return;

      _showMessage(
        'Lokasi berhasil diperbarui: $cityName',
        backgroundColor: AppTheme.emerald,
      );
    } on TimeoutException {
      _showMessage(
        'GPS terlalu lama merespons. Coba kembali.',
      );
    } catch (e) {
      debugPrint('GPS error: $e');

      _showMessage(
        'Gagal mengambil lokasi. Lokasi tersimpan tetap digunakan.',
      );
    } finally {
      if (mounted) {
        setState(() => _loadingGps = false);
      }
    }
  }

  // ==========================================
  // SNACKBAR
  // ==========================================

  void _showMessage(
    String message, {
    Color? backgroundColor,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: backgroundColor,
      ),
    );
  }

  // ==========================================
  // WAKTU SHOLAT BERIKUTNYA
  // ==========================================

  String _getNextPrayerName(JadwalSholat times) {
    final now = DateTime.now();

    final prayers = [
      ('Subuh', times.fajr),
      ('Dzuhur', times.dhuhr),
      ('Ashar', times.asr),
      ('Maghrib', times.maghrib),
      ('Isya', times.isha),
    ];

    for (final prayer in prayers) {
      if (prayer.$2.isAfter(now)) {
        return prayer.$1;
      }
    }

    return 'Subuh';
  }

  // ==========================================
  // BUILD
  // ==========================================

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    final times = _times;

    if (times == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Jadwal Sholat'),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.schedule,
                  size: 56,
                  color: Colors.grey,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Jadwal sholat belum tersedia.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _loadSaved,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final fmt = DateFormat('HH:mm');

    final nextPrayer = _getNextPrayerName(times);

    final rows = [
      (
        name: 'Imsak',
        time: fmt.format(times.imsak),
        icon: Icons.nightlight_round,
        highlight: false,
      ),
      (
        name: 'Subuh',
        time: fmt.format(times.fajr),
        icon: Icons.brightness_2,
        highlight: true,
      ),
      (
        name: 'Terbit',
        time: fmt.format(times.sunrise),
        icon: Icons.wb_sunny_outlined,
        highlight: false,
      ),
      (
        name: 'Dzuhur',
        time: fmt.format(times.dhuhr),
        icon: Icons.wb_sunny,
        highlight: true,
      ),
      (
        name: 'Ashar',
        time: fmt.format(times.asr),
        icon: Icons.wb_cloudy,
        highlight: true,
      ),
      (
        name: 'Maghrib',
        time: fmt.format(times.maghrib),
        icon: Icons.nights_stay,
        highlight: true,
      ),
      (
        name: 'Isya',
        time: fmt.format(times.isha),
        icon: Icons.nightlight,
        highlight: true,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Jadwal Sholat'),
        actions: [
          IconButton(
            tooltip: 'Perbarui lokasi GPS',
            onPressed: _loadingGps ? null : _updateFromGps,
            icon: _loadingGps
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.my_location_outlined),
          ),
        ],
      ),

      body: RefreshIndicator(
        onRefresh: _loadSaved,

        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),

          children: [
            // ==========================================
            // KARTU LOKASI
            // ==========================================

            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),

                child: Row(
                  children: [
                    const Icon(
                      Icons.place,
                      color: AppTheme.emerald,
                      size: 32,
                    ),

                    const SizedBox(width: 16),

                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(
                            _city,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 4),

                          const Text(
                            'Kemenag RI '
                            '(Subuh 20° • Isya 18°)',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),

                    Column(
                      children: [
                        const Text(
                          'Hanafi',
                          style: TextStyle(fontSize: 12),
                        ),

                        Switch(
                          value: _hanafi,

                          onChanged: (value) async {
                            try {
                              await PrefsService.setHanafiMadhab(
                                value,
                              );

                              if (!mounted) return;

                              setState(() {
                                _hanafi = value;
                              });

                              await _loadSaved();
                            } catch (e) {
                              _showMessage(
                                'Gagal mengubah mazhab: $e',
                              );
                            }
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

            // ==========================================
            // DAFTAR JADWAL SHOLAT
            // ==========================================

            Card(
              elevation: 2,

              child: Column(
                children: rows.asMap().entries.map((entry) {
                  final index = entry.key;
                  final row = entry.value;

                  final isNext = row.highlight &&
                      row.name == nextPrayer;

                  return Column(
                    children: [
                      ListTile(
                        leading: Icon(
                          row.icon,
                          color: isNext
                              ? AppTheme.emerald
                              : Colors.grey,
                          size: 28,
                        ),

                        title: Text(
                          row.name,
                          style: TextStyle(
                            fontWeight: isNext
                                ? FontWeight.bold
                                : FontWeight.w600,
                            color: isNext
                                ? AppTheme.emerald
                                : null,
                          ),
                        ),

                        trailing: Text(
                          row.time,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: isNext
                                ? FontWeight.bold
                                : FontWeight.w600,
                            color: isNext
                                ? AppTheme.emerald
                                : null,
                          ),
                        ),

                        tileColor: isNext
                            ? AppTheme.emerald.withValues(
                                alpha: 0.08,
                              )
                            : null,

                        shape: isNext
                            ? RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(8),
                              )
                            : null,
                      ),

                      if (index < rows.length - 1)
                        const Divider(
                          height: 1,
                          indent: 72,
                        ),
                    ],
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 16),

            // ==========================================
            // INFORMASI SHOLAT BERIKUTNYA
            // ==========================================

            Center(
              child: Text(
                'Waktu sholat berikutnya: $nextPrayer',
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),

            const SizedBox(height: 16),

            Center(
              child: Text(
                'Metode perhitungan: Kemenag RI',
                style: TextStyle(
                  color: Colors.grey.shade500,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
