import 'package:adhan/adhan.dart';

class PrayerService {
  static PrayerTimes getPrayerTimes({
    required double latitude,
    required double longitude,
    DateTime? date,
    Madhab madhab = Madhab.shafi,
  }) {
    final coordinates = Coordinates(latitude, longitude);
    final params = CalculationMethod.singapore.getParameters();
    // Standar Kemenag RI: Subuh 20°, Isya 18°
    params.fajrAngle = 20.0;
    params.ishaAngle = 18.0;
    params.madhab = madhab;

    final targetDate = date != null
        ? DateComponents.from(date)
        : DateComponents.from(DateTime.now());

    return PrayerTimes(coordinates, targetDate, params);
  }

  static DateTime getImsakTime(PrayerTimes times) {
    return times.fajr.subtract(const Duration(minutes: 10));
  }
}
