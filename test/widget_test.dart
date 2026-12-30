import 'package:adhan/adhan.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:alquran_dan_jadwal_sholat/main.dart';

void main() {
  test('AppConstants dan AppTheme memiliki nilai valid', () {
    expect(AppConstants.appName, 'Nur Qalbu');
    expect(AppConstants.packageName, 'id.nurqalbu.app');
    expect(AppConstants.defaultLat, closeTo(-6.2088, 0.0001));
    expect(AppConstants.defaultLng, closeTo(106.8456, 0.0001));
    expect(AppTheme.lightTheme.useMaterial3, isTrue);
    expect(AppTheme.darkTheme.useMaterial3, isTrue);
  });

  test('PrayerService menghitung waktu sholat dan imsak dengan benar', () {
    final times = PrayerService.getPrayerTimes(
      latitude: AppConstants.defaultLat,
      longitude: AppConstants.defaultLng,
      date: DateTime(2026, 12, 30),
      madhab: Madhab.shafi,
    );
    final imsak = PrayerService.getImsakTime(times);

    expect(imsak.isBefore(times.fajr), isTrue);
    expect(times.fajr.difference(imsak).inMinutes, 10);
    expect(times.maghrib.isAfter(times.dhuhr), isTrue);
    expect(times.isha.isAfter(times.maghrib), isTrue);
  });

  test('HijriService menghasilkan tanggal Hijriyah dengan koreksi hari', () {
    final base = HijriService.getToday(correctionDays: 0);
    final plusOne = HijriService.getToday(correctionDays: 1);

    expect(base.hYear, greaterThan(1400));
    expect(plusOne.hYear, greaterThan(1400));
  });
}
