import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../core/constants.dart';

class AdMobService {
  static InterstitialAd? _interstitialAd;
  static DateTime? _lastInterstitialShown;

  static Future<void> initialize() async {
    await MobileAds.instance.initialize();
    loadInterstitial();
  }

  static BannerAd createBannerAd() {
    return BannerAd(
      adUnitId: AppConstants.bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdFailedToLoad: (ad, error) => ad.dispose(),
      ),
    )..load();
  }

  static void loadInterstitial() {
    InterstitialAd.load(
      adUnitId: AppConstants.interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _interstitialAd = ad,
        onAdFailedToLoad: (error) => _interstitialAd = null,
      ),
    );
  }

  static void showInterstitialIfAllowed() {
    final now = DateTime.now();
    // Jeda minimal 3 menit antar interstitial
    if (_lastInterstitialShown != null &&
        now.difference(_lastInterstitialShown!).inMinutes < 3) {
      return;
    }
    if (_interstitialAd != null) {
      _interstitialAd!.show();
      _lastInterstitialShown = now;
      _interstitialAd = null;
      loadInterstitial();
    }
  }
}
