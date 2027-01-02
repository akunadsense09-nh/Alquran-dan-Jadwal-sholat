
import 'package:adhan/adhan.dart';

/// Model utama jadwal sholat Nur Qalbu.
class JadwalSholat {
  final DateTime fajr;
  final DateTime sunrise;
  final DateTime dhuhr;
  final DateTime asr;
  final DateTime maghrib;
  final DateTime isha;
  final DateTime imsak;

  const JadwalSholat({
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
  PrayerService._();

  /// Menghitung jadwal sholat dengan parameter Kemenag RI.
  static JadwalSholat getPrayerTimes({
    required double latitude,
    required double longitude,
    DateTime? date,
    Madhab madhab = Madhab.shafi,
    int imsakOffsetMinutes = 10,
  }) {
    if (latitude < -90 || latitude > 90) {
      throw ArgumentError('Latitude tidak valid.');
    }

    if (longitude < -180 || longitude > 180) {
      throw ArgumentError('Longitude tidak valid.');
    }

    if (imsakOffsetMinutes < 0) {
      throw ArgumentError('Offset Imsak tidak boleh negatif.');
    }

    final targetDate = date ?? DateTime.now();

    final coordinates = Coordinates(
      latitude,
      longitude,
    );

    final params = CalculationMethod.karachi.getParameters();

    // Parameter perhitungan Indonesia.
    params.fajrAngle = 20.0;
    params.ishaAngle = 18.0;
    params.madhab = madhab;

    params.highLatitudeRule =
        HighLatitudeRule.middle_of_the_night;

    final dateComponents = DateComponents.from(targetDate);

    final rawTimes = PrayerTimes(
      coordinates,
      dateComponents,
      params,
    );

    final fajr = _roundUpToNextMinute(rawTimes.fajr);

    return JadwalSholat(
      fajr: fajr,
      sunrise: _roundUpToNextMinute(rawTimes.sunrise),
      dhuhr: _roundUpToNextMinute(rawTimes.dhuhr),
      asr: _roundUpToNextMinute(rawTimes.asr),
      maghrib: _roundUpToNextMinute(rawTimes.maghrib),
      isha: _roundUpToNextMinute(rawTimes.isha),
      imsak: fajr.subtract(
        Duration(minutes: imsakOffsetMinutes),
      ),
    );
  }

  /// Membulatkan waktu ke atas ke menit berikutnya.
  static DateTime _roundUpToNextMinute(DateTime time) {
    final rounded = DateTime(
      time.year,
      time.month,
      time.day,
      time.hour,
      time.minute,
    );

    if (time.isAfter(rounded)) {
      return rounded.add(
        const Duration(minutes: 1),
      );
    }

    return rounded;
  }

  /// Mengambil waktu Imsak dari jadwal yang sudah dihitung.
  static DateTime getImsakTime(JadwalSholat jadwal) {
    return jadwal.imsak;
  }
}
