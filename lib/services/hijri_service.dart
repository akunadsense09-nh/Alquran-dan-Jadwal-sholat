import 'package:hijri/hijri_calendar.dart';

class HijriService {
  /// Inisialisasi kalender Hijriah
  static void init() {
    // ✅ setLocal, BUKAN setSetting
    HijriCalendar.setLocal('id');
  }

  /// Tanggal Hijriah hari ini dalam format lengkap
  static String getTodayFormatted() {
    final today = HijriCalendar.now();
    // ✅ getDayName() & getLongMonthName(), BUKAN longDayName
    return '${today.getDayName()}, ${today.hDay} ${today.getLongMonthName()} ${today.hYear} H';
  }

  /// Konversi Hijriah ke Masehi
  static DateTime toGregorian(int hYear, int hMonth, int hDay) {
    // ✅ hijriToGregorian(y, m, d), BUKAN toGregorian()
    return HijriCalendar().hijriToGregorian(hYear, hMonth, hDay);
  }

  /// Konversi Masehi ke Hijriah
  static HijriCalendar fromGregorian(DateTime date) {
    return HijriCalendar.fromDate(date);
  }

  /// Mendapatkan nama hari panjang
  static String getLongDayName(HijriCalendar hijriDate) {
    return hijriDate.getDayName();
  }

  /// Mendapatkan nama bulan panjang
  static String getLongMonthName(HijriCalendar hijriDate) {
    return hijriDate.getLongMonthName();
  }
}
