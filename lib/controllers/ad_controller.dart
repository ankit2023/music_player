import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdController extends GetxController {
  // Set isDebug to true for test ads, false for production ads
  static const bool isDebug = true;

  // Test Ad Unit IDs (Only 2 types: Banner and Interstitial)
  static const _testBannerAdUnit = "ca-app-pub-3940256099942544/6300978111";
  static const _testInterstitialAdUnit =
      "ca-app-pub-3940256099942544/1033173712";

  // Production Ad Unit IDs
  static const _homeScreenBannerAdUnit =
      "ca-app-pub-6431086869827222/7791996890";
  static const _playerScreenBannerAdUnit =
      "ca-app-pub-6431086869827222/3246833953";
  static const _searchScreenBannerAdUnit =
      "ca-app-pub-6431086869827222/7453586552";
  static const _settingsScreenBannerAdUnit =
      "ca-app-pub-6431086869827222/6703611667";
  static const _permissionScreenBannerAdUnit =
      "ca-app-pub-6431086869827222/9583860217";
  static const _appOpenInterstitialAdUnit =
      "ca-app-pub-6431086869827222/2335120880";

  final homeScreenBannerAd = Rxn<BannerAd>();
  final playerScreenBannerAd = Rxn<BannerAd>();
  final searchScreenBannerAd = Rxn<BannerAd>();
  final settingsScreenBannerAd = Rxn<BannerAd>();
  final permissionScreenBannerAd = Rxn<BannerAd>();

  final homeScreenBannerAdLoaded = false.obs;
  final playerScreenBannerAdLoaded = false.obs;
  final searchScreenBannerAdLoaded = false.obs;
  final settingsScreenBannerAdLoaded = false.obs;
  final permissionScreenBannerAdLoaded = false.obs;

  InterstitialAd? _appOpenInterstitialAd;
  bool _hasShownAppOpenAd = false;
  bool _isLoadingAppOpenAd = false;

  bool get hasShownAppOpenAd => _hasShownAppOpenAd;

  StreamSubscription<List<ConnectivityResult>>? _subscription;

  @override
  void onInit() {
    super.onInit();
    MobileAds.instance.initialize().then((value) {
      loadAndShowAppOpenInterstitialAd();

      homeScreenBannerAd.value = _getBannerAd(
        adUnitId: _homeScreenBannerAdUnit,
        adState: homeScreenBannerAdLoaded,
      );
      playerScreenBannerAd.value = _getBannerAd(
        adUnitId: _playerScreenBannerAdUnit,
        adState: playerScreenBannerAdLoaded,
        adSize: AdSize.largeBanner,
      );
      searchScreenBannerAd.value = _getBannerAd(
        adUnitId: _searchScreenBannerAdUnit,
        adState: searchScreenBannerAdLoaded,
      );
      settingsScreenBannerAd.value = _getBannerAd(
        adUnitId: _settingsScreenBannerAdUnit,
        adState: settingsScreenBannerAdLoaded,
      );
      permissionScreenBannerAd.value = _getBannerAd(
        adUnitId: _permissionScreenBannerAdUnit,
        adState: permissionScreenBannerAdLoaded,
      );

      _subscription = Connectivity().onConnectivityChanged.listen((event) {
        if (event.contains(ConnectivityResult.mobile) ||
            event.contains(ConnectivityResult.wifi)) {
          if (!_hasShownAppOpenAd &&
              _appOpenInterstitialAd == null &&
              !_isLoadingAppOpenAd) {
            loadAndShowAppOpenInterstitialAd();
          }
          if (!homeScreenBannerAdLoaded.value) {
            homeScreenBannerAd.value?.load();
          }
          if (!playerScreenBannerAdLoaded.value) {
            playerScreenBannerAd.value?.load();
          }
          if (!searchScreenBannerAdLoaded.value) {
            searchScreenBannerAd.value?.load();
          }
          if (!settingsScreenBannerAdLoaded.value) {
            settingsScreenBannerAd.value?.load();
          }
          if (!permissionScreenBannerAdLoaded.value) {
            permissionScreenBannerAd.value?.load();
          }
        }
      });
    });
  }

  void loadAndShowAppOpenInterstitialAd() {
    if (_hasShownAppOpenAd || _isLoadingAppOpenAd) return;

    _isLoadingAppOpenAd = true;
    InterstitialAd.load(
      adUnitId: isDebug ? _testInterstitialAdUnit : _appOpenInterstitialAdUnit,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (InterstitialAd ad) {
          _isLoadingAppOpenAd = false;
          _appOpenInterstitialAd = ad;
          _showAppOpenInterstitialAd();
        },
        onAdFailedToLoad: (LoadAdError error) {
          _isLoadingAppOpenAd = false;
          _appOpenInterstitialAd = null;
          debugPrint('InterstitialAd failed to load: $error');
        },
      ),
    );
  }

  void _showAppOpenInterstitialAd() {
    if (_appOpenInterstitialAd == null || _hasShownAppOpenAd) return;

    _appOpenInterstitialAd!.fullScreenContentCallback =
        FullScreenContentCallback(
          onAdShowedFullScreenContent: (ad) {
            _hasShownAppOpenAd = true;
          },
          onAdDismissedFullScreenContent: (ad) {
            ad.dispose();
            _appOpenInterstitialAd = null;
          },
          onAdFailedToShowFullScreenContent: (ad, AdError error) {
            ad.dispose();
            _appOpenInterstitialAd = null;
          },
        );

    _appOpenInterstitialAd!.show();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _appOpenInterstitialAd?.dispose();
    homeScreenBannerAd.value?.dispose();
    permissionScreenBannerAd.value?.dispose();
    searchScreenBannerAd.value?.dispose();
    settingsScreenBannerAd.value?.dispose();
    playerScreenBannerAd.value?.dispose();
    super.dispose();
  }

  BannerAd _getBannerAd({
    required String adUnitId,
    required RxBool adState,
    AdSize adSize = AdSize.banner,
  }) {
    return BannerAd(
      size: adSize,
      adUnitId: isDebug ? _testBannerAdUnit : adUnitId,
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          adState.value = true;
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          adState.value = false;
        },
      ),
      request: const AdRequest(),
    );
  }
}
