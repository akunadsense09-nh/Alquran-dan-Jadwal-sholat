import 'package:hijri/hijri_calendar.dart';

class HijriService {
  static HijriCalendar getToday({int correctionDays = 0}) {
    final adjusted = DateTime.now().add(Duration(days: correctionDays));
    return HijriCalendar.fromDate(adjusted);
  }

  static HijriCalendar fromGregorian(DateTime date, {int correctionDays = 0}) {
    final adjusted = date.add(Duration(days: correctionDays));
    return HijriCalendar.fromDate(adjusted);
  }

  static DateTime toGregorian(int hYear, int hMonth, int hDay) {
    final hDate = HijriCalendar()
      ..hYear = hYear
      ..hMonth = hMonth
      ..hDay = hDay;
    return hDate.hijriToGregorian(hYear, hMonth, hDay);
  }
}
