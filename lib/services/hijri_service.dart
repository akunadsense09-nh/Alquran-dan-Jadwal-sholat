import 'package:hijri/hijri_calendar.dart';

class HijriService {
  /// SANGAT PENTING: Inisialisasi pengaturan wilayah Hijriah.
  /// Perbedaan wilayah (Saudi, Indonesia, Malaysia) bisa menggeser tanggal 1 hari.
  static void initialize({String country = 'indonesia'}) {
    // Set pengaturan default agar perhitungan sesuai dengan wilayah pengguna
    HijriCalendar.setSetting(country: country); 
  }

  /// Mendapatkan tanggal Hijriah hari ini dengan opsi koreksi hari (+/-)
  static HijriCalendar getToday({int correctionDays = 0}) {
    final adjustedDate = DateTime.now().add(Duration(days: correctionDays));
    return HijriCalendar.fromDate(adjustedDate);
  }

  /// Mengkonversi DateTime (Masehi) ke Hijriah
  static HijriCalendar fromGregorian(DateTime date, {int correctionDays = 0}) {
    final adjustedDate = date.add(Duration(days: correctionDays));
    return HijriCalendar.fromDate(adjustedDate);
  }

  /// Mengkonversi tanggal Hijriah ke DateTime (Masehi)
  static DateTime toGregorian(int hYear, int hMonth, int hDay) {
    // PERBAIKAN: Pada package 'hijri', kita cukup set properti instance.
    // Method konversi TIDAK membutuhkan parameter karena ia membaca dari 
    // properti instance (hYear, hMonth, hDay) yang sudah di-set.
    final hDate = HijriCalendar()
      ..hYear = hYear
      ..hMonth = hMonth
      ..hDay = hDay;
      
    // Catatan: Gunakan `toGregorian()` (atau `hijriToGregorian()` tanpa argumen 
    // tergantung versi package yang Anda pakai). Jangan masukkan parameter lagi.
    return hDate.toGregorian(); 
  }

  /// [BONUS] Helper untuk memformat tanggal Hijriah agar siap ditampilkan di UI
  static String formatHijri(HijriCalendar date, {bool showDayName = false}) {
    final day = date.hDay;
    final monthName = date.longMonthName; // Nama bulan penuh (misal: Ramadhan)
    final year = date.hYear;

    if (showDayName) {
      final dayName = date.longDayName; // Nama hari (misal: Senin)
      return '$dayName, $day $monthName $year H';
    }
    
    return '$day $monthName $year H';
  }
}
