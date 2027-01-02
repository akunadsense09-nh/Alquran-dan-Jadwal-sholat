import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants.dart';

class PrefsService {
  static const _kLat = 'lat';
  static const _kLng = 'lng';
  static const _kCity = 'city';
  static const _kHijriCorr = 'hijri_correction';
  static const _kArabicSize = 'arabic_font_size';
  static const _kTransSize = 'translation_font_size';
  static const _kLastSurah = 'last_surah';
  static const _kLastAyah = 'last_ayah';
  static const _kMadhabHanafi = 'madhab_hanafi';

  // PERBAIKAN 1: Simpan instance agar tidak membaca disk berulang kali
  static SharedPreferences? _instance;

  /// PENTING: Panggil method ini sekali di main() sebelum runApp()
  static Future<void> initialize() async {
    _instance ??= await SharedPreferences.getInstance();
  }

  // Helper untuk mendapatkan instance yang sudah terinisialisasi
  static SharedPreferences get _prefs {
    if (_instance == null) {
      throw StateError(
        'PrefsService belum diinisialisasi. Panggil PrefsService.initialize() di main().',
      );
    }
    return _instance!;
  }

  static Future<({double lat, double lng, String city})> getLocation() async {
    return (
      lat: _prefs.getDouble(_kLat) ?? AppConstants.defaultLat,
      lng: _prefs.getDouble(_kLng) ?? AppConstants.defaultLng,
      city: _prefs.getString(_kCity) ?? AppConstants.defaultCity,
    );
  }

  static Future<void> setLocation(double lat, double lng, String city) async {
    // Gunakan setString, setDouble secara berurutan (shared_preferences sudah menangani ini dengan baik)
    await _prefs.setDouble(_kLat, lat);
    await _prefs.setDouble(_kLng, lng);
    await _prefs.setString(_kCity, city);
  }

  static Future<int> getHijriCorrection() async =>
      _prefs.getInt(_kHijriCorr) ?? 0;

  static Future<void> setHijriCorrection(int value) async =>
      await _prefs.setInt(_kHijriCorr, value.clamp(-2, 2)); // Dinaikkan ke -2..2 untuk antisipasi perbedaan hisab 2 hari

  static Future<double> getArabicFontSize() async =>
      _prefs.getDouble(_kArabicSize) ?? 28.0;

  static Future<void> setArabicFontSize(double size) async =>
      // PERBAIKAN 2: Batasi ukuran font agar UI tidak crash atau menjadi tidak terbaca
      await _prefs.setDouble(_kArabicSize, size.clamp(16.0, 72.0));

  static Future<double> getTranslationFontSize() async =>
      _prefs.getDouble(_kTransSize) ?? 15.

  static Future<void> setTranslationFontSize(double size) async =>
      await _prefs.setDouble(_kTransSize, size.clamp(10.0, 36.0));

  static Future<({int surah, int ayah})?> getLastRead() async {
    final s = _prefs.getInt(_kLastSurah);
    final a = _prefs.getInt(_kLastAyah);
    if (s == null || a == null) return null;
    return (surah: s, ayah: a);
  }

  static Future<void> setLastRead(int surah, int ayah) async {
    await _prefs.setInt(_kLastSurah, surah);
    await _prefs.setInt(_kLastAyah, ayah);
  }

  // PERBAIKAN 3: Tambahkan method untuk mereset progress bacaan (misal: user ingin mulai dari awal)
  static Future<void> clearLastRead() async {
    await _prefs.remove(_kLastSurah);
    await _prefs.remove(_kLastAyah);
  }

  static Future<bool> isHanafiMadhab() async =>
      _prefs.getBool(_kMadhabHanafi) ?? false;

  static Future<void> setHanafiMadhab(bool value) async =>
      await _prefs.setBool(_kMadhabHanafi, value);

  // PERBAIKAN 4: Tambahkan fitur reset semua pengaturan (berguna untuk tombol "Reset Aplikasi" di halaman Pengaturan)
  static Future<void> resetAllSettings() async {
    await _prefs.clear();
  }
}
