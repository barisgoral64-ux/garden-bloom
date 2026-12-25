import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../core/config/monetization_config.dart';

/// Manages Google AdMob Rewarded and Interstitial ads with automatic preloading
/// and graceful fallback when offline or running on unsupported platforms.
class AdService {
  RewardedAd? _rewardedAd;
  InterstitialAd? _interstitialAd;
  bool _initialized = false;

  bool get isRewardedReady => _rewardedAd != null;

  Future<void> initialize() async {
    if (_initialized || kIsWeb) return;
    try {
      await MobileAds.instance.initialize();
      _initialized = true;
      loadRewardedAd();
      loadInterstitialAd();
    } catch (_) {
      // Safe fallback in unit tests or emulators without Play Services.
    }
  }

  void loadRewardedAd() {
    if (!_initialized) return;
    RewardedAd.load(
      adUnitId: MonetizationConfig.rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedAd = ad;
        },
        onAdFailedToLoad: (_) {
          _rewardedAd = null;
        },
      ),
    );
  }

  void loadInterstitialAd() {
    if (!_initialized) return;
    InterstitialAd.load(
      adUnitId: MonetizationConfig.interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
        },
        onAdFailedToLoad: (_) {
          _interstitialAd = null;
        },
      ),
    );
  }

  /// Displays a Rewarded Ad and invokes [onRewardEarned] when completed.
  /// Returns true if the reward was granted.
  Future<bool> showRewardedAd({required VoidCallback onRewardEarned}) async {
    final ad = _rewardedAd;
    if (ad == null) {
      loadRewardedAd();
      if (kDebugMode) {
        // Allow testing reward flow in debug mode when offline.
        onRewardEarned();
        return true;
      }
      return false;
    }

    final completer = Completer<bool>();
    bool rewarded = false;

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _rewardedAd = null;
        loadRewardedAd();
        if (!completer.isCompleted) completer.complete(rewarded);
      },
      onAdFailedToShowFullScreenContent: (ad, _) {
        ad.dispose();
        _rewardedAd = null;
        loadRewardedAd();
        if (!completer.isCompleted) completer.complete(false);
      },
    );

    await ad.show(
      onUserEarnedReward: (_, __) {
        rewarded = true;
        onRewardEarned();
      },
    );

    return completer.future;
  }

  /// Shows a non-intrusive interstitial every N completed levels unless ads are removed.
  Future<void> maybeShowInterstitial({
    required int completedLevel,
    required bool adsRemoved,
  }) async {
    if (adsRemoved) return;
    if (completedLevel % MonetizationConfig.interstitialEveryNLevels != 0) {
      return;
    }

    final ad = _interstitialAd;
    if (ad == null) {
      loadInterstitialAd();
      return;
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _interstitialAd = null;
        loadInterstitialAd();
      },
      onAdFailedToShowFullScreenContent: (ad, _) {
        ad.dispose();
        _interstitialAd = null;
        loadInterstitialAd();
      },
    );

    await ad.show();
  }

  void dispose() {
    _rewardedAd?.dispose();
    _interstitialAd?.dispose();
  }
}
