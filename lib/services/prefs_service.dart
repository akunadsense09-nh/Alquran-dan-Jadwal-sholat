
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

  static SharedPreferences? _instance;

  static Future<void> initialize() async {
    _instance ??= await SharedPreferences.getInstance();
  }

  static SharedPreferences get _prefs {
    final instance = _instance;
    if (instance == null) {
      throw StateError(
        'PrefsService belum diinisialisasi. '
        'Panggil PrefsService.initialize() sebelum runApp().',
      );
    }
    return instance;
  }

  static Future<({double lat, double lng, String city})>
      getLocation() async {
    return (
      lat: _prefs.getDouble(_kLat) ?? AppConstants.defaultLat,
      lng: _prefs.getDouble(_kLng) ?? AppConstants.defaultLng,
      city: _prefs.getString(_kCity) ?? AppConstants.defaultCity,
    );
  }

  static Future<void> setLocation(
    double lat,
    double lng,
    String city,
  ) async {
    if (!lat.isFinite || lat < -90 || lat > 90) {
      throw ArgumentError.value(lat, 'lat');
    }
    if (!lng.isFinite || lng < -180 || lng > 180) {
      throw ArgumentError.value(lng, 'lng');
    }

    await _prefs.setDouble(_kLat, lat);
    await _prefs.setDouble(_kLng, lng);
    await _prefs.setString(_kCity, city.trim());
  }

  static Future<int> getHijriCorrection() async =>
      _prefs.getInt(_kHijriCorr) ?? 0;

  static Future<void> setHijriCorrection(int value) async {
    await _prefs.setInt(
      _kHijriCorr,
      value.clamp(-2, 2).toInt(),
    );
  }

  static Future<double> getArabicFontSize() async =>
      _prefs.getDouble(_kArabicSize) ?? 28.0;

  static Future<void> setArabicFontSize(double size) async {
    if (!size.isFinite) return;
    await _prefs.setDouble(
      _kArabicSize,
      size.clamp(16.0, 72.0).toDouble(),
    );
  }

  static Future<double> getTranslationFontSize() async =>
      _prefs.getDouble(_kTransSize) ?? 15.0;

  static Future<void> setTranslationFontSize(double size) async {
    if (!size.isFinite) return;
    await _prefs.setDouble(
      _kTransSize,
      size.clamp(10.0, 36.0).toDouble(),
    );
  }

  static Future<({int surah, int ayah})?> getLastRead() async {
    final surah = _prefs.getInt(_kLastSurah);
    final ayah = _prefs.getInt(_kLastAyah);

    if (surah == null || ayah == null) return null;
    if (surah < 1 || surah > 114 || ayah < 1) return null;

    return (surah: surah, ayah: ayah);
  }

  static Future<void> setLastRead(int surah, int ayah) async {
    if (surah < 1 || surah > 114 || ayah < 1) {
      throw ArgumentError('Nomor surat atau ayat tidak valid.');
    }

    await _prefs.setInt(_kLastSurah, surah);
    await _prefs.setInt(_kLastAyah, ayah);
  }

  static Future<void> clearLastRead() async {
    await _prefs.remove(_kLastSurah);
    await _prefs.remove(_kLastAyah);
  }

  static Future<bool> isHanafiMadhab() async =>
      _prefs.getBool(_kMadhabHanafi) ?? false;

  static Future<void> setHanafiMadhab(bool value) async {
    await _prefs.setBool(_kMadhabHanafi, value);
  }

  // Kompatibilitas dengan pemanggilan lama.
  static Future<({double lat, double lng, String city})> location() =>
      getLocation();

  static Future<int> hijriCorrection() =>
      getHijriCorrection();

  static Future<bool> hanafi() =>
      isHanafiMadhab();

  static Future<({int surah, int ayah})?> lastRead() =>
      getLastRead();

  static Future<void> setTranslatFontSize(double size) =>
      setTranslationFontSize(size);

  static Future<void> resetAllSettings() async {
    await _prefs.remove(_kLat);
    await _prefs.remove(_kLng);
    await _prefs.remove(_kCity);
    await _prefs.remove(_kHijriCorr);
    await _prefs.remove(_kArabicSize);
    await _prefs.remove(_kTransSize);
    await _prefs.remove(_kLastSurah);
    await _prefs.remove(_kLastAyah);
    await _prefs.remove(_kMadhabHanafi);
  }
}
