import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../ads/ad_config.dart';
import '../ads/app_open_ad_manager.dart';

/// Senior-architected AdService coordinating Google Mobile Ads initialization,
/// App Open Ad lifecycle management, and Banner Ad configurations.
class AdService with WidgetsBindingObserver {
  AdService() {
    _appOpenAdManager = AppOpenAdManager();
  }

  // ---------------------------------------------------------------------------
  // Static Configurations & Backwards Compatibility
  // ---------------------------------------------------------------------------
  static bool get isDebug => AdConfig.isDebug;
  static set isDebug(bool value) => AdConfig.isDebug = value;

  static const String appId = AdConfig.appId;
  static const String prodAppOpenAdUnitId = AdConfig.prodAppOpenAdUnitId;
  static const String prodBannerAdUnitId = AdConfig.prodBannerAdUnitId;
  static const String prodSongDetailsBannerAdUnitId =
      AdConfig.prodSongDetailsBannerAdUnitId;

  static const String testAppOpenAdUnitId = AdConfig.testAppOpenAdUnitId;
  static const String testBannerAdUnitId = AdConfig.testBannerAdUnitId;

  static String get appOpenAdUnitId => AdConfig.appOpenAdUnitId;
  static String get bannerAdUnitId => AdConfig.bannerAdUnitId;
  static String get songDetailsBannerAdUnitId =>
      AdConfig.songDetailsBannerAdUnitId;

  // ---------------------------------------------------------------------------
  // Internal State & Managers
  // ---------------------------------------------------------------------------
  bool _isInitialized = false;
  late final AppOpenAdManager _appOpenAdManager;
  DateTime? _backgroundTimestamp;

  // ---------------------------------------------------------------------------
  // Public State Getters
  // ---------------------------------------------------------------------------
  bool get isInitialized => _isInitialized;
  bool get isShowingAppOpenAd => _appOpenAdManager.isShowingAd;
  bool get isAppOpenAdAvailable => _appOpenAdManager.isAdAvailable;

  // ---------------------------------------------------------------------------
  // Initialization
  // ---------------------------------------------------------------------------
  /// Initializes the Google Mobile Ads SDK and preloads the first App Open ad.
  Future<void> init() async {
    if (_isInitialized) return;

    try {
      await MobileAds.instance.initialize();
      _isInitialized = true;
      WidgetsBinding.instance.addObserver(this);

      debugPrint(
        '[AdService] Google Mobile Ads initialized successfully (isDebug: $isDebug)',
      );

      // Preload App Open ad in background immediately
      preloadAppOpenAd();
    } catch (e, stackTrace) {
      debugPrint('[AdService] Error initializing MobileAds: $e\n$stackTrace');
    }
  }

  // ---------------------------------------------------------------------------
  // App Open Ads
  // ---------------------------------------------------------------------------
  /// Preloads an App Open Ad into cache.
  void preloadAppOpenAd() {
    if (!_isInitialized) return;
    _appOpenAdManager.loadAd();
  }

  /// Displays the App Open ad.
  ///
  /// Shows immediately if cached, or awaits the in-flight load up to [timeout]
  /// so that on app launch or open, the ad is displayed as soon as it arrives!
  Future<bool> showAppOpenAd({
    bool isAppLaunch = false,
    Duration timeout = const Duration(seconds: 8),
    VoidCallback? onAdDismissed,
  }) async {
    if (!_isInitialized) {
      onAdDismissed?.call();
      return false;
    }
    return _appOpenAdManager.showAd(
      isAppLaunch: isAppLaunch,
      timeout: timeout,
      onAdDismissed: onAdDismissed,
    );
  }

  // ---------------------------------------------------------------------------
  // Lifecycle Management (App Open Ad on Resume with 30-minute threshold)
  // ---------------------------------------------------------------------------
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // If an App Open ad is currently displaying full-screen, ignore transitions
    // caused by the ad overlay itself.
    if (isShowingAppOpenAd) return;

    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        // App is minimized or transitioned into the background.
        _backgroundTimestamp ??= DateTime.now();
        debugPrint(
          '[AdService] App moved to background at: $_backgroundTimestamp',
        );
        break;

      case AppLifecycleState.resumed:
        _handleAppResume();
        break;

      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        break;
    }
  }

  void _handleAppResume() {
    if (_backgroundTimestamp != null) {
      final elapsed = DateTime.now().difference(_backgroundTimestamp!);
      _backgroundTimestamp = null;

      debugPrint(
        '[AdService] App resumed. Minimized duration: '
        '${elapsed.inMinutes}m ${elapsed.inSeconds % 60}s '
        '(Required threshold: ${AdConfig.appOpenBackgroundThreshold.inMinutes}m)',
      );

      if (elapsed >= AdConfig.appOpenBackgroundThreshold) {
        debugPrint(
          '[AdService] Minimized duration >= 30 min. Showing App Open ad...',
        );
        showAppOpenAd();
      } else {
        debugPrint(
          '[AdService] Minimized duration < 30 min (${elapsed.inMinutes}m < 30m). '
          'App Open ad suppressed for optimal user experience.',
        );
        // Preload next ad in background so it's ready when the threshold is met
        preloadAppOpenAd();
      }
    } else {
      // Cold start resume or initial launch
      preloadAppOpenAd();
    }
  }

  // ---------------------------------------------------------------------------
  // Cleanup
  // ---------------------------------------------------------------------------
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _appOpenAdManager.dispose();
  }
}
