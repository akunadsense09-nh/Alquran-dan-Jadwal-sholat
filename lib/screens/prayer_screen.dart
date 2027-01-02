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
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Layanan GPS mati. Menggunakan lokasi tersimpan.'),
            ),
          );
        }
        return;
      }

      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      final granted = perm == LocationPermission.always ||
          perm == LocationPermission.whileInUse;
      if (!granted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Izin lokasi ditolak. Menggunakan lokasi tersimpan.'),
            ),
          );
        }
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
          cityName = marks.first.locality ??
              marks.first.subAdministrativeArea ??
              cityName;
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
            (
              name: 'Imsak',
              time: fmt.format(PrayerService.getImsakTime(times)),
            ),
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
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.my_location),
            tooltip: 'Perbarui lokasi GPS',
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
              title: Text(
                _city,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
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
          ...rows.map(
            (r) => Card(
              child: ListTile(
                title: Text(
                  r.name,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                trailing: Text(
                  r.time,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.emerald,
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
