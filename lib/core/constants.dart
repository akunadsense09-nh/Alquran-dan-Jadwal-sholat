class AppConstants {
  static const String appName = 'Nur Qalbu';
  static const String packageName = 'id.nurqalbu.app';

  // Diambil dari --dart-define saat build GitHub Actions.
  // Default menggunakan Test Ad Unit ID resmi Google AdMob untuk development.
  static const String bannerAdUnitId = String.fromEnvironment(
    'ADMOB_BANNER_ID',
    defaultValue: 'ca-app-pub-3940256099942544/6300978111',
  );
  static const String interstitialAdUnitId = String.fromEnvironment(
    'ADMOB_INTERSTITIAL_ID',
    defaultValue: 'ca-app-pub-3940256099942544/1033173712',
  );

  // Koordinat default (Jakarta, Indonesia) jika GPS & internet mati saat pertama dibuka
  static const double defaultLat = -6.2088;
  static const double defaultLng = 106.8456;
  static const String defaultCity = 'Jakarta, Indonesia';
}
