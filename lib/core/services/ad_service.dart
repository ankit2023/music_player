import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../constants/ad_constants.dart';

class AdService with WidgetsBindingObserver {
  bool _isInitialized = false;
  InterstitialAd? _interstitialAd;
  bool _isLoadingInterstitial = false;
  bool _isShowingInterstitial = false;
  bool _showWhenLoaded = false;
  Timer? _showWhenLoadedTimeout;
  DateTime? _lastAdDismissedTime;
  DateTime? _appPausedTime;

  bool get isInitialized => _isInitialized;
  bool get isShowingInterstitial => _isShowingInterstitial;
  bool get isDebug => AdConstants.isDebug;
  set isDebug(bool value) => AdConstants.isDebug = value;

  Future<void> init() async {
    if (_isInitialized) return;
    try {
      await MobileAds.instance.initialize();
      await MobileAds.instance.updateRequestConfiguration(
        RequestConfiguration(
          testDeviceIds: AdConstants.testDeviceIds,
        ),
      );
      _isInitialized = true;
      WidgetsBinding.instance.addObserver(this);
      debugPrint(
        '[AdService] Google Mobile Ads initialized successfully (isDebug: $isDebug)',
      );

      // Preload first interstitial ad immediately on app launch
      preloadInterstitial();
    } catch (e) {
      debugPrint('[AdService] Error initializing MobileAds: $e');
    }
  }

  /// Preloads an interstitial ad in the background so it's ready to be shown.
  void preloadInterstitial() {
    if (_isLoadingInterstitial || _interstitialAd != null) return;

    final adUnitId = AdConstants.interstitialAdUnitId;
    _isLoadingInterstitial = true;

    debugPrint(
      '[AdService] Preloading interstitial ad ($adUnitId, isDebug: $isDebug)...',
    );

    InterstitialAd.load(
      adUnitId: adUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          debugPrint('[AdService] InterstitialAd preloaded successfully');
          _isLoadingInterstitial = false;
          _interstitialAd = ad;

          if (_showWhenLoaded) {
            _showWhenLoaded = false;
            _showWhenLoadedTimeout?.cancel();
            _showWhenLoadedTimeout = null;
            _showLoadedInterstitial();
          }
        },
        onAdFailedToLoad: (LoadAdError error) {
          debugPrint(
            '[AdService] InterstitialAd failed to preload: ${error.message} (code: ${error.code})',
          );
          _isLoadingInterstitial = false;
          _interstitialAd = null;
          _showWhenLoaded = false;
          _showWhenLoadedTimeout?.cancel();
          _showWhenLoadedTimeout = null;
        },
      ),
    );
  }

  /// Shows an interstitial ad when the app is launched or reopened.
  void showAppOpenAd() {
    if (_isShowingInterstitial) {
      debugPrint('[AdService] Full-screen ad already displaying. Skipping.');
      return;
    }

    // Cooldown check: prevent back-to-back ad shows within 15 seconds
    final lastDismissed = _lastAdDismissedTime;
    if (lastDismissed != null &&
        DateTime.now().difference(lastDismissed).inSeconds < 15) {
      debugPrint(
        '[AdService] Ad cooldown active (${DateTime.now().difference(lastDismissed).inSeconds}s < 15s). Skipping.',
      );
      return;
    }

    // If an ad is already preloaded and ready, show it immediately
    if (_interstitialAd != null) {
      debugPrint('[AdService] Interstitial ad ready. Showing app open ad.');
      _showLoadedInterstitial();
      return;
    }

    // If ad is currently loading (common on cold start), queue it to show as soon as loaded
    if (_isLoadingInterstitial) {
      debugPrint(
        '[AdService] Interstitial ad currently loading. Will show immediately upon load.',
      );
      _showWhenLoaded = true;
      _showWhenLoadedTimeout?.cancel();
      _showWhenLoadedTimeout = Timer(const Duration(seconds: 10), () {
        if (_showWhenLoaded) {
          debugPrint(
            '[AdService] App open ad load timeout expired (10s). Cancelling auto-show.',
          );
          _showWhenLoaded = false;
        }
      });
      return;
    }

    // If no ad is loaded or loading, trigger load & show
    debugPrint('[AdService] No ad ready. Loading and showing app open ad...');
    _showWhenLoaded = true;
    _showWhenLoadedTimeout?.cancel();
    _showWhenLoadedTimeout = Timer(const Duration(seconds: 10), () {
      if (_showWhenLoaded) {
        _showWhenLoaded = false;
      }
    });
    preloadInterstitial();
  }

  void _showLoadedInterstitial() {
    final ad = _interstitialAd;
    if (ad == null) return;

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (ad) {
        debugPrint('[AdService] InterstitialAd full screen displayed');
        _isShowingInterstitial = true;
      },
      onAdDismissedFullScreenContent: (ad) {
        debugPrint('[AdService] InterstitialAd dismissed by user');
        _isShowingInterstitial = false;
        _lastAdDismissedTime = DateTime.now();
        ad.dispose();
        _interstitialAd = null;
        // Preload next interstitial ad so it's ready for next resume/open
        preloadInterstitial();
      },
      onAdFailedToShowFullScreenContent: (ad, AdError error) {
        debugPrint(
          '[AdService] InterstitialAd failed to show: ${error.message} (code: ${error.code})',
        );
        _isShowingInterstitial = false;
        ad.dispose();
        _interstitialAd = null;
        preloadInterstitial();
      },
    );

    ad.show();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      // Only track background pause if this pause wasn't triggered by our own full screen ad
      if (!_isShowingInterstitial) {
        _appPausedTime = DateTime.now();
      }
    } else if (state == AppLifecycleState.resumed) {
      if (_isShowingInterstitial) return;

      final pausedTime = _appPausedTime;
      _appPausedTime = null;

      // If user minimized the app for at least 2 seconds, trigger app open full screen ad
      if (pausedTime != null &&
          DateTime.now().difference(pausedTime).inSeconds >= 2) {
        debugPrint(
          '[AdService] App resumed from background. Triggering app open full screen ad...',
        );
        showAppOpenAd();
      }
    }
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _showWhenLoadedTimeout?.cancel();
    _showWhenLoadedTimeout = null;
    _interstitialAd?.dispose();
    _interstitialAd = null;
  }
}
