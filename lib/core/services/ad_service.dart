import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../constants/ad_constants.dart';

class AdService with WidgetsBindingObserver {
  bool _isInitialized = false;
  InterstitialAd? _interstitialAd;
  bool _isLoadingInterstitial = false;
  bool _isShowingInterstitial = false;
  DateTime? _lastAdShownTime;
  DateTime? _appPausedTime;

  bool get isInitialized => _isInitialized;
  bool get isShowingInterstitial => _isShowingInterstitial;
  bool get isDebug => AdConstants.isDebug;
  set isDebug(bool value) => AdConstants.isDebug = value;

  Future<void> init() async {
    if (_isInitialized) return;
    try {
      await MobileAds.instance.initialize();
      _isInitialized = true;
      WidgetsBinding.instance.addObserver(this);
      debugPrint(
        '[AdService] Google Mobile Ads initialized successfully (isDebug: $isDebug)',
      );

      loadAndShowInterstitial(isAppOpen: true);
    } catch (e) {
      debugPrint('[AdService] Error initializing MobileAds: $e');
    }
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _interstitialAd?.dispose();
    _interstitialAd = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _appPausedTime = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      if (_isShowingInterstitial) return;

      final pausedTime = _appPausedTime;
      _appPausedTime = null;

      if (pausedTime != null &&
          DateTime.now().difference(pausedTime).inSeconds >= 5) {
        final lastShown = _lastAdShownTime;

        if (lastShown == null ||
            DateTime.now().difference(lastShown).inSeconds >= 20) {
          debugPrint(
            '[AdService] App resumed from background. Triggering app open interstitial ad...',
          );
          loadAndShowInterstitial(isAppOpen: true);
        }
      }
    }
  }

  void loadAndShowInterstitial({bool isAppOpen = false}) {
    if (_isShowingInterstitial || _isLoadingInterstitial) {
      debugPrint(
        '[AdService] Interstitial already loading or showing. Skipping.',
      );
      return;
    }

    if (_interstitialAd != null) {
      _showLoadedInterstitial();
      return;
    }

    _isLoadingInterstitial = true;
    debugPrint(
      '[AdService] Loading interstitial ad (${AdConstants.interstitialAdUnitId}, isDebug: $isDebug)...',
    );

    InterstitialAd.load(
      adUnitId: AdConstants.interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          debugPrint('[AdService] InterstitialAd loaded successfully');
          _isLoadingInterstitial = false;
          _interstitialAd = ad;
          if (isAppOpen) {
            _showLoadedInterstitial();
          }
        },
        onAdFailedToLoad: (LoadAdError error) {
          debugPrint(
            '[AdService] InterstitialAd failed to load: ${error.message} (code: ${error.code})',
          );
          _isLoadingInterstitial = false;
          _interstitialAd = null;
        },
      ),
    );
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
        _lastAdShownTime = DateTime.now();
        ad.dispose();
        _interstitialAd = null;
      },
      onAdFailedToShowFullScreenContent: (ad, AdError error) {
        debugPrint(
          '[AdService] InterstitialAd failed to show: ${error.message} (code: ${error.code})',
        );
        _isShowingInterstitial = false;
        ad.dispose();
        _interstitialAd = null;
      },
    );

    ad.show();
  }
}
