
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

  double _latitude = -6.2088;
  double _longitude = 106.8456;

  bool _hanafi = false;
  bool _loadingGps = false;
  bool _isLoading = true;

  int _loadRequest = 0;

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  // Memuat lokasi dan menghitung jadwal sholat.
  Future<void> _loadSaved() async {
    final requestId = ++_loadRequest;

    if (mounted) {
      setState(() => _isLoading = true);
    }

    try {
      final location = await PrefsService.getLocation();
      final hanafi = await PrefsService.isHanafiMadhab();

      final times = PrayerService.getPrayerTimes(
        latitude: location.lat,
        longitude: location.lng,
        date: DateTime.now(),
        madhab: hanafi ? Madhab.hanafi : Madhab.shafi,
      );

      if (!mounted || requestId != _loadRequest) return;

      setState(() {
        _city = location.city;
        _latitude = location.lat;
        _longitude = location.lng;
        _hanafi = hanafi;
        _times = times;
      });
    } catch (e, stackTrace) {
      debugPrint('PrayerScreen load error: $e');
      debugPrintStack(stackTrace: stackTrace);

      if (mounted && requestId == _loadRequest) {
        _showMessage('Gagal memuat jadwal sholat. Silakan coba kembali.');
      }
    } finally {
      if (mounted && requestId == _loadRequest) {
        setState(() => _isLoading = false);
      }
    }
  }

  // Memperbarui lokasi berdasarkan GPS.
  Future<void> _updateFromGps() async {
    if (_loadingGps) return;

    setState(() => _loadingGps = true);

    try {
      final serviceEnabled =
          await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        _showMessage(
          'GPS belum aktif. Aktifkan GPS untuk memperbarui lokasi.',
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
          'Izin lokasi ditolak permanen. '
          'Aktifkan izin lokasi melalui Pengaturan aplikasi.',
        );
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 20),
        ),
      ).timeout(const Duration(seconds: 25));

      var cityName =
          '${position.latitude.toStringAsFixed(4)}, '
          '${position.longitude.toStringAsFixed(4)}';

      // Mencoba mendapatkan nama kota dari koordinat GPS.
      try {
        final marks = await placemarkFromCoordinates(
          position.latitude,
          position.longitude,
        ).timeout(const Duration(seconds: 10));

        if (marks.isNotEmpty) {
          final place = marks.first;

          final candidates = [
            place.locality,
            place.subAdministrativeArea,
            place.administrativeArea,
          ];

          for (final candidate in candidates) {
            if (candidate != null && candidate.trim().isNotEmpty) {
              cityName = candidate.trim();
              break;
            }
          }
        }
      } catch (e) {
        debugPrint('Reverse geocoding gagal: $e');
      }

      // Simpan koordinat agar tetap tersedia saat offline.
      await PrefsService.setLocation(
        position.latitude,
        position.longitude,
        cityName,
      );

      if (!mounted) return;

      await _loadSaved();

      if (!mounted) return;

      _showMessage(
        'Lokasi berhasil diperbarui: $cityName',
        backgroundColor: AppTheme.emerald,
      );
    } on TimeoutException {
      _showMessage(
        'GPS terlalu lama merespons. Periksa sinyal GPS dan coba kembali.',
      );
    } catch (e, stackTrace) {
      debugPrint('GPS error: $e');
      debugPrintStack(stackTrace: stackTrace);

      _showMessage(
        'Gagal mengambil lokasi. Lokasi tersimpan tetap digunakan.',
      );
    } finally {
      if (mounted) {
        setState(() => _loadingGps = false);
      }
    }
  }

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

  // Menghitung waktu sholat berikutnya, termasuk Subuh besok.
  ({String name, DateTime time}) _getNextPrayer(
    JadwalSholat times,
  ) {
    final now = DateTime.now();

    final prayers = [
      (name: 'Subuh', time: times.fajr),
      (name: 'Dzuhur', time: times.dhuhr),
      (name: 'Ashar', time: times.asr),
      (name: 'Maghrib', time: times.maghrib),
      (name: 'Isya', time: times.isha),
    ];

    for (final prayer in prayers) {
      if (prayer.time.isAfter(now)) {
        return prayer;
      }
    }

    final tomorrow = DateTime(
      now.year,
      now.month,
      now.day + 1,
    );

    final tomorrowTimes = PrayerService.getPrayerTimes(
      latitude: _latitude,
      longitude: _longitude,
      date: tomorrow,
      madhab: _hanafi ? Madhab.hanafi : Madhab.shafi,
    );

    return (
      name: 'Subuh',
      time: tomorrowTimes.fajr,
    );
  }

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
    final nextPrayer = _getNextPrayer(times);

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
                      color: Colors.white,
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
            // Kartu lokasi.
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
                        crossAxisAlignment: CrossAxisAlignment.start,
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
                            'Metode sudut Subuh 20° • Isya 18°',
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
                              await PrefsService.setHanafiMadhab(value);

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

            // Daftar waktu sholat.
            Card(
              elevation: 2,
              child: Column(
                children: rows.asMap().entries.map((entry) {
                  final index = entry.key;
                  final row = entry.value;

                  final isNext = row.highlight &&
                      row.name == nextPrayer.name;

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
                            ? AppTheme.emerald.withValues(alpha: 0.08)
                            : null,
                        shape: isNext
                            ? RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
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

            // Informasi sholat berikutnya.
            Center(
              child: Column(
                children: [
                  Text(
                    'Waktu sholat berikutnya: ${nextPrayer.name}',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    fmt.format(nextPrayer.time),
                    style: const TextStyle(
                      color: AppTheme.emerald,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (nextPrayer.time.day != DateTime.now().day)
                    const Text(
                      'Jadwal untuk hari berikutnya',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            Center(
              child: Text(
                'Metode perhitungan: sudut Subuh 20° dan Isya 18°',
                textAlign: TextAlign.center,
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
