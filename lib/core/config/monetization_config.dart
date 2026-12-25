import 'dart:io';

/// Central Google Play & App Store monetization IDs.
///
/// IMPORTANT: Keep [useTestAds] = true during development and testing.
/// Set [useTestAds] = false and paste your real AdMob Unit IDs right before
/// building your Google Play production App Bundle (.aab).
abstract final class MonetizationConfig {
  static const bool useTestAds = true;

  // --- Official Google AdMob Test IDs ---
  static const String _androidTestRewarded = 'ca-app-pub-3940256099942544/5224354917';
  static const String _androidTestInterstitial = 'ca-app-pub-3940256099942544/1033173712';
  static const String _iosTestRewarded = 'ca-app-pub-3940256099942544/1712485313';
  static const String _iosTestInterstitial = 'ca-app-pub-3940256099942544/4411468910';

  // --- Replace with your real AdMob Unit IDs for production ---
  static const String _androidProdRewarded = 'ca-app-pub-XXXXXXXXXXXXXXXX/YYYYYYYYYY';
  static const String _androidProdInterstitial = 'ca-app-pub-XXXXXXXXXXXXXXXX/ZZZZZZZZZZ';
  static const String _iosProdRewarded = 'ca-app-pub-XXXXXXXXXXXXXXXX/AAAAAAAAAA';
  static const String _iosProdInterstitial = 'ca-app-pub-XXXXXXXXXXXXXXXX/BBBBBBBBBB';

  static String get rewardedAdUnitId {
    if (Platform.isIOS) {
      return useTestAds ? _iosTestRewarded : _iosProdRewarded;
    }
    return useTestAds ? _androidTestRewarded : _androidProdRewarded;
  }

  static String get interstitialAdUnitId {
    if (Platform.isIOS) {
      return useTestAds ? _iosTestInterstitial : _iosProdInterstitial;
    }
    return useTestAds ? _androidTestInterstitial : _androidProdInterstitial;
  }

  /// Show an interstitial ad at most once every N completed levels.
  static const int interstitialEveryNLevels = 3;

  // --- Google Play Console & App Store Connect IAP Product SKUs ---
  static const String skuCoins500 = 'gb_coins_500';
  static const String skuCoins1500 = 'gb_coins_1500';
  static const String skuStarterBundle = 'gb_starter_bundle';
  static const String skuRemoveAds = 'gb_remove_ads';

  static const Set<String> allProductIds = {
    skuCoins500,
    skuCoins1500,
    skuStarterBundle,
    skuRemoveAds,
  };
}
