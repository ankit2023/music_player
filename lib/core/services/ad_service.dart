import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdService with WidgetsBindingObserver {
  static bool isDebug = kDebugMode;

  static const String appId = 'ca-app-pub-6431086869827222~3893701219';

  static const String prodInterstitialAdUnitId =
      'ca-app-pub-6431086869827222/2335120880';
  static const String prodBannerAdUnitId =
      'ca-app-pub-6431086869827222/9317349676';

  static const String testInterstitialAdUnitId =
      'ca-app-pub-3940256099942544/1033173712';
  static const String testBannerAdUnitId =
      'ca-app-pub-3940256099942544/6300978111';

  static String get interstitialAdUnitId =>
      isDebug ? testInterstitialAdUnitId : prodInterstitialAdUnitId;

  static String get bannerAdUnitId =>
      isDebug ? testBannerAdUnitId : prodBannerAdUnitId;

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

  Future<void> init() async {
    if (_isInitialized) return;
    try {
      await MobileAds.instance.initialize();
      _isInitialized = true;
      WidgetsBinding.instance.addObserver(this);
      debugPrint(
        '[AdService] Google Mobile Ads initialized successfully (isDebug: $isDebug)',
      );

      preloadInterstitial();
    } catch (e) {
      debugPrint('[AdService] Error initializing MobileAds: $e');
    }
  }

  BannerAd createBannerAd({
    required AdSize size,
    required void Function(BannerAd ad) onAdLoaded,
    required void Function(BannerAd ad, LoadAdError error) onAdFailedToLoad,
  }) {
    final adUnitId = bannerAdUnitId;
    return BannerAd(
      adUnitId: adUnitId,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) => onAdLoaded(ad as BannerAd),
        onAdFailedToLoad: (ad, error) =>
            onAdFailedToLoad(ad as BannerAd, error),
      ),
    );
  }

  void preloadInterstitial() {
    if (_isLoadingInterstitial || _interstitialAd != null) return;

    final adUnitId = interstitialAdUnitId;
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

  void showAppOpenAd() {
    if (_isShowingInterstitial) {
      debugPrint('[AdService] Full-screen ad already displaying. Skipping.');
      return;
    }

    final lastDismissed = _lastAdDismissedTime;
    if (lastDismissed != null &&
        DateTime.now().difference(lastDismissed).inSeconds < 15) {
      debugPrint(
        '[AdService] Ad cooldown active (${DateTime.now().difference(lastDismissed).inSeconds}s < 15s). Skipping.',
      );
      return;
    }

    if (_interstitialAd != null) {
      debugPrint('[AdService] Interstitial ad ready. Showing app open ad.');
      _showLoadedInterstitial();
      return;
    }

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
      if (!_isShowingInterstitial) {
        _appPausedTime = DateTime.now();
      }
    } else if (state == AppLifecycleState.resumed) {
      if (_isShowingInterstitial) return;

      final pausedTime = _appPausedTime;
      _appPausedTime = null;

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
