import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hijri/hijri_calendar.dart';

void main() {
  test('Perhitungan waktu sholat Kemenag RI dan imsak valid', () {
    final coordinates = Coordinates(-6.2088, 106.8456);
    final params = CalculationMethod.singapore.getParameters()
      ..fajrAngle = 20.0
      ..ishaAngle = 18.0
      ..madhab = Madhab.shafi;

    final times = PrayerTimes(
      coordinates,
      DateComponents.from(DateTime(2026, 12, 30)),
      params,
    );
    final imsak = times.fajr.subtract(const Duration(minutes: 10));

    expect(imsak.isBefore(times.fajr), isTrue);
    expect(times.fajr.difference(imsak).inMinutes, 10);
    expect(times.maghrib.isAfter(times.dhuhr), isTrue);
    expect(times.isha.isAfter(times.maghrib), isTrue);
  });

  test('Kalender Hijriyah menghasilkan tahun valid', () {
    final today = HijriCalendar.fromDate(DateTime(2026, 12, 30));
    final adjusted = HijriCalendar.fromDate(DateTime(2026, 12, 31));

    expect(today.hYear, greaterThan(1400));
    expect(adjusted.hYear, greaterThan(1400));
  });

  testWidgets('MaterialApp dasar dapat di-render', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Text('Nur Qalbu')),
      ),
    );

    expect(find.text('Nur Qalbu'), findsOneWidget);
  });
}
