import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../core/constants.dart';

class AdMobService {
  static InterstitialAd? _interstitialAd;
  static DateTime? _lastInterstitialShown;
  static bool _isInitialized = false;

  static Future<void> initialize() async {
    if (_isInitialized) return;
    await MobileAds.instance.initialize();
    _isInitialized = true;
    loadInterstitial();
  }

  static BannerAd createBannerAd() {
    return BannerAd(
      adUnitId: AppConstants.bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        // PERBAIKAN: gunakan block body { }, bukan => if (...)
        onAdLoaded: (ad) {
          if (kDebugMode) print('Banner Ad loaded.');
        },
        onAdFailedToLoad: (ad, error) {
          if (kDebugMode) print('Banner Ad failed to load: $error');
          ad.dispose();
        },
        onAdOpened: (ad) {
          if (kDebugMode) print('Banner Ad opened.');
        },
        onAdClosed: (ad) {
          if (kDebugMode) print('Banner Ad closed.');
        },
      ),
    )..load();
  }

  static void loadInterstitial() {
    InterstitialAd.load(
      adUnitId: AppConstants.interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          if (kDebugMode) print('Interstitial Ad loaded.');
          _interstitialAd = ad;
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdShowedFullScreenContent: (ad) {
              if (kDebugMode) print('Interstitial ad showed.');
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              if (kDebugMode) print('Interstitial failed to show: $error');
              ad.dispose();
              _interstitialAd = null;
              loadInterstitial();
            },
            onAdDismissedFullScreenContent: (ad) {
              if (kDebugMode) print('Interstitial dismissed.');
              ad.dispose();
              _interstitialAd = null;
              loadInterstitial();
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

  static Future<void> showInterstitialIfAllowed() async {
    final now = DateTime.now();
    if (_lastInterstitialShown != null &&
        now.difference(_lastInterstitialShown!) < const Duration(minutes: 3)) {
      return;
    }
    if (_interstitialAd != null) {
      _lastInterstitialShown = now;
      await _interstitialAd!.show();
    }
  }
}
