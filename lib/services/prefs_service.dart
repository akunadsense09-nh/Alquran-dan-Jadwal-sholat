
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants.dart';

class PrefsService {
  PrefsService._();

  static const String _kLat = 'lat';
  static const String _kLng = 'lng';
  static const String _kCity = 'city';
  static const String _kHijriCorr = 'hijri_correction';
  static const String _kArabicSize = 'arabic_font_size';
  static const String _kTransSize = 'translation_font_size';
  static const String _kLastSurah = 'last_surah';
  static const String _kLastAyah = 'last_ayah';
  static const String _kMadhabHanafi = 'madhab_hanafi';

  static SharedPreferences? _instance;

  /// Inisialisasi SharedPreferences.
  static Future<void> initialize() async {
    _instance ??= await SharedPreferences.getInstance();
  }

  /// Mengambil instance SharedPreferences.
  static SharedPreferences get _prefs {
    final instance = _instance;

    if (instance == null) {
      throw StateError(
        'PrefsService belum diinisialisasi. '
        'Panggil PrefsService.initialize() di main().',
      );
    }

    return instance;
  }

  /// Mengambil lokasi terakhir yang tersimpan.
  static Future<({double lat, double lng, String city})>
      getLocation() async {
    final prefs = _prefs;

    final lat = prefs.getDouble(_kLat) ?? AppConstants.defaultLat;
    final lng = prefs.getDouble(_kLng) ?? AppConstants.defaultLng;
    final city = prefs.getString(_kCity) ?? AppConstants.defaultCity;

    return (
      lat: lat,
      lng: lng,
      city: city,
    );
  }

  /// Menyimpan lokasi pengguna.
  static Future<void> setLocation(
    double lat,
    double lng,
    String city,
  ) async {
    if (!lat.isFinite || lat < -90 || lat > 90) {
      throw ArgumentError.value(lat, 'lat', 'Latitude tidak valid.');
    }

    if (!lng.isFinite || lng < -180 || lng > 180) {
      throw ArgumentError.value(lng, 'lng', 'Longitude tidak valid.');
    }

    final normalizedCity = city.trim();

    if (normalizedCity.isEmpty) {
      throw ArgumentError.value(
        city,
        'city',
        'Nama kota tidak boleh kosong.',
      );
    }

    final prefs = _prefs;

    await prefs.setDouble(_kLat, lat);
    await prefs.setDouble(_kLng, lng);
    await prefs.setString(_kCity, normalizedCity);
  }

  /// Mengambil koreksi kalender Hijriah.
  static Future<int> getHijriCorrection() async {
    return _prefs.getInt(_kHijriCorr) ?? 0;
  }

  /// Menyimpan koreksi kalender Hijriah (-2 sampai +2).
  static Future<void> setHijriCorrection(int value) async {
    final corrected = value.clamp(-2, 2).toInt();

    await _prefs.setInt(_kHijriCorr, corrected);
  }

  /// Mengambil ukuran font Arab.
  static Future<double> getArabicFontSize() async {
    return _prefs.getDouble(_kArabicSize) ?? 28.0;
  }

  /// Menyimpan ukuran font Arab (16 sampai 72).
  static Future<void> setArabicFontSize(double size) async {
    if (!size.isFinite) {
      throw ArgumentError.value(size, 'size', 'Ukuran font tidak valid.');
    }

    final corrected = size.clamp(16.0, 72.0).toDouble();

    await _prefs.setDouble(_kArabicSize, corrected);
  }

  /// Mengambil ukuran font terjemahan.
  static Future<double> getTranslationFontSize() async {
    return _prefs.getDouble(_kTransSize) ?? 15.0;
  }

  /// Menyimpan ukuran font terjemahan (10 sampai 36).
  static Future<void> setTranslationFontSize(double size) async {
    if (!size.isFinite) {
      throw ArgumentError.value(size, 'size', 'Ukuran font tidak valid.');
    }

    final corrected = size.clamp(10.0, 36.0).toDouble();

    await _prefs.setDouble(_kTransSize, corrected);
  }

  /// Mengambil posisi terakhir membaca Al-Qur'an.
  static Future<({int surah, int ayah})?> getLastRead() async {
    final prefs = _prefs;

    final surah = prefs.getInt(_kLastSurah);
    final ayah = prefs.getInt(_kLastAyah);

    if (surah == null || ayah == null) {
      return null;
    }

    if (surah < 1 || surah > 114 || ayah < 1) {
      return null;
    }

    return (
      surah: surah,
      ayah: ayah,
    );
  }

  /// Menyimpan posisi terakhir membaca Al-Qur'an.
  static Future<void> setLastRead(int surah, int ayah) async {
    if (surah < 1 || surah > 114) {
      throw ArgumentError.value(surah, 'surah', 'Nomor surah tidak valid.');
    }

    if (ayah < 1) {
      throw ArgumentError.value(ayah, 'ayah', 'Nomor ayat tidak valid.');
    }

    final prefs = _prefs;

    await prefs.setInt(_kLastSurah, surah);
    await prefs.setInt(_kLastAyah, ayah);
  }

  /// Menghapus posisi terakhir membaca.
  static Future<void> clearLastRead() async {
    final prefs = _prefs;

    await prefs.remove(_kLastSurah);
    await prefs.remove(_kLastAyah);
  }

  /// Mengecek apakah menggunakan mazhab Hanafi.
  /// Default false = Syafi'i.
  static Future<bool> isHanafiMadhab() async {
    return _prefs.getBool(_kMadhabHanafi) ?? false;
  }

  /// Menyimpan pilihan mazhab.
  static Future<void> setHanafiMadhab(bool value) async {
    await _prefs.setBool(_kMadhabHanafi, value);
  }

  /// Menghapus seluruh pengaturan tersimpan.
  static Future<void> resetAllSettings() async {
    await _prefs.clear();
  }
}
