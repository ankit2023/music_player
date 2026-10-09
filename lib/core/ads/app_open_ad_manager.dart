import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_config.dart';

typedef AppOpenAdLoader = void Function({
  required String adUnitId,
  required AdRequest request,
  required AppOpenAdLoadCallback adLoadCallback,
});

/// Manages loading, caching, and showing of AdMob App Open Ads.
///
/// Guarantees that App Open ads show upon app launch/open and whenever the app resumes.
class AppOpenAdManager {
  AppOpenAdManager({this.onAdDismissedCallback, AppOpenAdLoader? adLoader})
    : _adLoader = adLoader ?? AppOpenAd.load;

  final AppOpenAdLoader _adLoader;
  final VoidCallback? onAdDismissedCallback;

  AppOpenAd? _appOpenAd;
  DateTime? _appOpenLoadTime;
  DateTime? _lastDismissedTime;
  bool _isLoading = false;
  bool _isShowingAd = false;
  bool _showWhenLoaded = false;
  Completer<bool>? _loadCompleter;

  bool get isLoading => _isLoading;
  bool get isShowingAd => _isShowingAd;

  /// AdMob App Open ads are valid for up to 4 hours.
  bool get isAdAvailable {
    final ad = _appOpenAd;
    final loadTime = _appOpenLoadTime;
    if (ad == null || loadTime == null) return false;
    return DateTime.now().difference(loadTime) < AdConfig.appOpenAdMaxAge;
  }

  /// Loads an App Open Ad into cache. Returns a Future completing when the load finishes.
  Future<bool> loadAd() {
    if (isAdAvailable) {
      debugPrint('[AppOpenAdManager] Valid App Open Ad is already in cache.');
      return Future.value(true);
    }

    if (_isLoading) {
      debugPrint(
        '[AppOpenAdManager] Ad is already loading; returning existing completer.',
      );
      return _loadCompleter?.future ?? Future.value(false);
    }

    // Clean up expired ad if present
    if (_appOpenAd != null) {
      _appOpenAd?.dispose();
      _appOpenAd = null;
      _appOpenLoadTime = null;
    }

    _isLoading = true;
    _loadCompleter = Completer<bool>();
    final adUnitId = AdConfig.appOpenAdUnitId;

    debugPrint(
      '[AppOpenAdManager] Requesting App Open Ad ($adUnitId, isDebug: ${AdConfig.isDebug})...',
    );

    try {
      _adLoader(
        adUnitId: adUnitId,
        request: const AdRequest(),
        adLoadCallback: AppOpenAdLoadCallback(
          onAdLoaded: (ad) {
            debugPrint('[AppOpenAdManager] App Open Ad loaded successfully.');
            _isLoading = false;
            _appOpenAd = ad;
            _appOpenLoadTime = DateTime.now();
            if (_loadCompleter != null && !_loadCompleter!.isCompleted) {
              _loadCompleter!.complete(true);
            }
            if (_showWhenLoaded && !_isShowingAd) {
              debugPrint(
                '[AppOpenAdManager] Ad finished loading during app launch. Displaying immediately...',
              );
              _showWhenLoaded = false;
              _displayCurrentAd();
            }
          },
          onAdFailedToLoad: (LoadAdError error) {
            debugPrint(
              '[AppOpenAdManager] Failed to load App Open Ad: ${error.message} (code: ${error.code})',
            );
            _isLoading = false;
            _appOpenAd = null;
            _appOpenLoadTime = null;
            if (_loadCompleter != null && !_loadCompleter!.isCompleted) {
              _loadCompleter!.complete(false);
            }
          },
        ),
      );
    } catch (e) {
      debugPrint('[AppOpenAdManager] Exception starting App Open ad load: $e');
      _isLoading = false;
      if (_loadCompleter != null && !_loadCompleter!.isCompleted) {
        _loadCompleter!.complete(false);
      }
    }

    return _loadCompleter!.future;
  }

  /// Shows the App Open ad.
  ///
  /// If the ad is already loaded, it displays immediately.
  /// If an ad is currently loading on app launch/open, it awaits the load (up to [timeout])
  /// and shows the ad the instant it is ready!
  Future<bool> showAd({
    bool isAppLaunch = false,
    Duration timeout = const Duration(seconds: 8),
    VoidCallback? onAdDismissed,
  }) async {
    if (_isShowingAd) {
      debugPrint('[AppOpenAdManager] An App Open ad is already displaying.');
      onAdDismissed?.call();
      return false;
    }

    // Cooldown check between immediate consecutive shows (skipped on app launch)
    if (!isAppLaunch &&
        _lastDismissedTime != null &&
        DateTime.now().difference(_lastDismissedTime!) <
            AdConfig.appOpenCooldown) {
      debugPrint('[AppOpenAdManager] App Open ad cooldown active.');
      onAdDismissed?.call();
      return false;
    }

    // 1. If ad is available now, show it immediately!
    if (isAdAvailable) {
      _showWhenLoaded = false;
      return _displayCurrentAd(onAdDismissed: onAdDismissed);
    }

    // 2. If app is opening from cold launch, mark _showWhenLoaded so that
    // as soon as AdMob finishes loading, the ad is displayed automatically!
    if (isAppLaunch) {
      _showWhenLoaded = true;
    }

    debugPrint(
      '[AppOpenAdManager] Ad not cached yet. Awaiting load (up to ${timeout.inSeconds}s, isAppLaunch: $isAppLaunch)...',
    );
    loadAd();

    try {
      final success = await (_loadCompleter?.future ?? Future.value(false))
          .timeout(timeout, onTimeout: () => false);

      if (success && isAdAvailable && !_isShowingAd) {
        _showWhenLoaded = false;
        return _displayCurrentAd(onAdDismissed: onAdDismissed);
      }
    } catch (e) {
      debugPrint('[AppOpenAdManager] Error or timeout waiting for ad: $e');
    }

    _showWhenLoaded = false;
    onAdDismissed?.call();
    return false;
  }

  bool _displayCurrentAd({VoidCallback? onAdDismissed}) {
    final ad = _appOpenAd;
    if (ad == null) {
      onAdDismissed?.call();
      return false;
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (ad) {
        debugPrint('[AppOpenAdManager] App Open Ad displayed full screen.');
        _isShowingAd = true;
      },
      onAdDismissedFullScreenContent: (ad) {
        debugPrint('[AppOpenAdManager] App Open Ad dismissed by user.');
        _isShowingAd = false;
        _lastDismissedTime = DateTime.now();
        ad.dispose();
        _appOpenAd = null;
        _appOpenLoadTime = null;
        onAdDismissed?.call();
        onAdDismissedCallback?.call();

        // Immediately preload next ad so it's ready for next resume/open
        loadAd();
      },
      onAdFailedToShowFullScreenContent: (ad, AdError error) {
        debugPrint(
          '[AppOpenAdManager] App Open Ad failed to show: ${error.message} (code: ${error.code})',
        );
        _isShowingAd = false;
        ad.dispose();
        _appOpenAd = null;
        _appOpenLoadTime = null;
        onAdDismissed?.call();
        onAdDismissedCallback?.call();

        // Preload next ad
        loadAd();
      },
    );

    ad.show();
    return true;
  }

  void dispose() {
    _appOpenAd?.dispose();
    _appOpenAd = null;
    _appOpenLoadTime = null;
    _isLoading = false;
    _isShowingAd = false;
  }
}
