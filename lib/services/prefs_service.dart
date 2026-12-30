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

  static Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  static Future<({double lat, double lng, String city})> getLocation() async {
    final p = await _prefs;
    return (
      lat: p.getDouble(_kLat) ?? AppConstants.defaultLat,
      lng: p.getDouble(_kLng) ?? AppConstants.defaultLng,
      city: p.getString(_kCity) ?? AppConstants.defaultCity,
    );
  }

  static Future<void> setLocation(double lat, double lng, String city) async {
    final p = await _prefs;
    await p.setDouble(_kLat, lat);
    await p.setDouble(_kLng, lng);
    await p.setString(_kCity, city);
  }

  static Future<int> getHijriCorrection() async =>
      (await _prefs).getInt(_kHijriCorr) ?? 0;

  static Future<void> setHijriCorrection(int value) async =>
      (await _prefs).setInt(_kHijriCorr, value.clamp(-1, 1));

  static Future<double> getArabicFontSize() async =>
      (await _prefs).getDouble(_kArabicSize) ?? 28.0;

  static Future<void> setArabicFontSize(double size) async =>
      (await _prefs).setDouble(_kArabicSize, size);

  static Future<double> getTranslationFontSize() async =>
      (await _prefs).getDouble(_kTransSize) ?? 15.0;

  static Future<void> setTranslationFontSize(double size) async =>
      (await _prefs).setDouble(_kTransSize, size);

  static Future<({int surah, int ayah})?> getLastRead() async {
    final p = await _prefs;
    final s = p.getInt(_kLastSurah);
    final a = p.getInt(_kLastAyah);
    if (s == null || a == null) return null;
    return (surah: s, ayah: a);
  }

  static Future<void> setLastRead(int surah, int ayah) async {
    final p = await _prefs;
    await p.setInt(_kLastSurah, surah);
    await p.setInt(_kLastAyah, ayah);
  }

  static Future<bool> isHanafiMadhab() async =>
      (await _prefs).getBool(_kMadhabHanafi) ?? false;

  static Future<void> setHanafiMadhab(bool value) async =>
      (await _prefs).setBool(_kMadhabHanafi, value);
}
