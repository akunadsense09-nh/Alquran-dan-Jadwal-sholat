import 'package:adhan/adhan.dart';

/// Model data jadwal sholat yang sudah dibulatkan ke atas (menit terdekat).
/// Pembulatan ke atas adalah standar resmi Jadwal Sholat di Indonesia (Kemenag).
class JadwalSholat {
  final DateTime fajr;
  final DateTime sunrise;
  final DateTime dhuhr;
  final DateTime asr;
  final DateTime maghrib;
  final DateTime isha;
  final DateTime imsak;

  JadwalSholat({
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
    required this.imsak,
  });
}

class PrayerService {
  /// Menghitung waktu sholat dengan standar Kemenag RI (Subuh 20°, Isya 18°).
  /// Hasil waktu otomatis dibulatkan ke atas (ceil) ke menit terdekat.
  static JadwalSholat getPrayerTimes({
    required double latitude,
    required double longitude,
    DateTime? date,
    Madhab madhab = Madhab.shafi,
    int imsakOffsetMinutes = 10, // Default 10 menit sebelum Subuh
  }) {
    final coordinates = Coordinates(latitude, longitude);

    // 1. Gunakan Karachi sebagai base (paling stabil untuk khatulistiwa), lalu override
    final params = CalculationMethod.karachi.getParameters();
    params.fajrAngle = 20.0; // Standar Kemenag RI
    params.ishaAngle = 18.0; // Standar Kemenag RI
    params.madhab = madhab;

    // ✅ PERBAIKAN: middleOfTheNight → middle_of_the_night (snake_case)
    params.highLatitudeRule = HighLatitudeRule.middle_of_the_night;

    final targetDate = date ?? DateTime.now();
    final dateComponents = DateComponents.from(targetDate);

    // 2. Hitung waktu mentah dari package adhan
    final rawTimes = PrayerTimes(coordinates, dateComponents, params);

    // 3. Kembalikan dalam bentuk model yang sudah dibulatkan
    return JadwalSholat(
      fajr: _roundUpToNextMinute(rawTimes.fajr),
      sunrise: _roundUpToNextMinute(rawTimes.sunrise),
      dhuhr: _roundUpToNextMinute(rawTimes.dhuhr),
      asr: _roundUpToNextMinute(rawTimes.asr),
      maghrib: _roundUpToNextMinute(rawTimes.maghrib),
      isha: _roundUpToNextMinute(rawTimes.isha),
      imsak: _roundUpToNextMinute(
        rawTimes.fajr,
      ).subtract(Duration(minutes: imsakOffsetMinutes)),
    );
  }

  /// Helper untuk membulatkan waktu ke atas (ceil) ke menit terdekat.
  /// Contoh: 04:15:01 menjadi 04:16:00.
  /// Ini MENCEGAH notifikasi muncul sebelum waktu sholat sebenarnya tiba.
  static DateTime _roundUpToNextMinute(DateTime time) {
    final rounded = DateTime(
      time.year,
      time.month,
      time.day,
      time.hour,
      time.minute,
    );
    if (time.isAfter(rounded)) {
      return rounded.add(const Duration(minutes: 1));
    }
    return rounded;
  }
}
