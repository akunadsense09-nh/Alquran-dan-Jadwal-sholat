import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../core/constants.dart';

class AdMobService {
  static InterstitialAd? _interstitialAd;
  static DateTime? _lastInterstitialShown;
  static bool _isInitialized = false;

  /// Inisialisasi AdMob. Pastikan hanya dipanggil sekali di main.dart.
  static Future<void> initialize() async {
    if (_isInitialized) return;
    
    await MobileAds.instance.initialize();
    _isInitialized = true;
    
    loadInterstitial();
  }

  /// Membuat Banner Ad. 
  /// PENTING: Panggil `bannerAd.dispose()` di dalam `dispose()` Widget Anda.
  static BannerAd createBannerAd() {
    return BannerAd(
      adUnitId: AppConstants.bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (kDebugMode) print('Banner Ad loaded.');
        },
        onAdFailedToLoad: (ad, error) {
          if (kDebugMode) print('Banner Ad failed to load: $error');
          ad.dispose();
        },
        onAdOpened: (ad) => if (kDebugMode) print('Banner Ad opened.'),
        onAdClosed: (ad) => if (kDebugMode) print('Banner Ad closed.'),
      ),
    )..load();
  }

  /// Memuat Interstitial Ad
  static void loadInterstitial() {
    InterstitialAd.load(
      adUnitId: AppConstants.interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          if (kDebugMode) print('Interstitial Ad loaded.');
          _interstitialAd = ad;
          
          // SANGAT PENTING: Handle lifecycle iklan full-screen
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdShowedFullScreenContent: (ad) {
              if (kDebugMode) print('Interstitial ad showed.');
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              if (kDebugMode) print('Interstitial failed to show: $error');
              ad.dispose();
              _interstitialAd = null;
              loadInterstitial(); // Coba muat ulang jika gagal tampil
            },
            onAdDismissedFullScreenContent: (ad) {
              if (kDebugMode) print('Interstitial dismissed.');
              ad.dispose(); // Wajib dispose untuk mencegah memory leak
              _interstitialAd = null;
              loadInterstitial(); // Muat iklan berikutnya
            },
          );
        },
        onAdFailedToLoad: (error) {
          if (kDebugMode) print('Interstitial failed to load: $error');
          _interstitialAd = null;
        },
      ),
    );
  }

  /// Menampilkan Interstitial Ad jika sudah lewat 3 menit
  static Future<void> showInterstitialIfAllowed() async {
    final now = DateTime.now();
    
    // Cek batas waktu (3 menit)
    if (_lastInterstitialShown != null &&
        now.difference(_lastInterstitialShown!) < const Duration(minutes: 3)) {
      return;
    }

    if (_interstitialAd != null) {
      _lastInterstitialShown = now;
      await _interstitialAd!.show();
      
      // Jangan set _interstitialAd = null di sini.
      // Biarkan fullScreenContentCallback yang menanganinya saat iklan ditutup.
    }
  }
}
