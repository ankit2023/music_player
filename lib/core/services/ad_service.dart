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

  // Banner Ad Management & Preloading
  final Map<String, PreloadedBanner> _preloadedBanners = {};
  final Map<String, Completer<PreloadedBanner?>> _loadingCompleters = {};
  final Map<String, DateTime> _lastRequestTimes = {};
  final Map<String, Timer> _cooldownTimers = {};
  final Map<String, int> _retryAttempts = {};
  static const Duration _minRequestInterval = Duration(seconds: 8);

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

      // Preload song details banner in advance so it is immediately visible on first open
      preloadBanner(
        placementId: 'song_details',
        size: AdSize.largeBanner,
        fallbackSize: AdSize.banner,
      );
    } catch (e) {
      debugPrint('[AdService] Error initializing MobileAds: $e');
    }
  }

  /// Preloads a banner ad for a specific [placementId] in the background.
  /// If [fallbackSize] is provided, it will automatically attempt that size if [size] fails (e.g. NO_FILL).
  void preloadBanner({
    required String placementId,
    AdSize size = AdSize.banner,
    AdSize? fallbackSize,
  }) {
    if (!_isInitialized) return;

    // Already preloaded and waiting
    if (_preloadedBanners.containsKey(placementId)) {
      debugPrint(
        '[AdService] Banner for "$placementId" is already preloaded and ready.',
      );
      return;
    }

    // Already actively fetching
    if (_loadingCompleters.containsKey(placementId)) {
      debugPrint(
        '[AdService] Banner for "$placementId" is currently loading.',
      );
      return;
    }

    // Rate-limiting cooldown protection: prevent spamming AdMob
    final lastRequest = _lastRequestTimes[placementId];
    if (lastRequest != null) {
      final elapsed = DateTime.now().difference(lastRequest);
      if (elapsed < _minRequestInterval) {
        final remaining = _minRequestInterval - elapsed;
        debugPrint(
          '[AdService] Cooldown active for "$placementId". Scheduling preload in ${remaining.inSeconds + 1}s',
        );
        _cooldownTimers[placementId]?.cancel();
        _cooldownTimers[placementId] = Timer(
          remaining + const Duration(milliseconds: 500),
          () {
            preloadBanner(
              placementId: placementId,
              size: size,
              fallbackSize: fallbackSize,
            );
          },
        );
        return;
      }
    }

    _loadBannerInternal(
      placementId: placementId,
      size: size,
      fallbackSize: fallbackSize,
    );
  }

  void _loadBannerInternal({
    required String placementId,
    required AdSize size,
    AdSize? fallbackSize,
    Completer<PreloadedBanner?>? existingCompleter,
  }) {
    _lastRequestTimes[placementId] = DateTime.now();
    final completer = existingCompleter ?? Completer<PreloadedBanner?>();
    _loadingCompleters[placementId] = completer;

    debugPrint(
      '[AdService] Requesting banner ad for "$placementId" (${size.width}x${size.height})...',
    );

    late final BannerAd bannerAd;
    bannerAd = BannerAd(
      adUnitId: bannerAdUnitId,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          debugPrint(
            '[AdService] Banner ad loaded successfully for "$placementId" (${size.width}x${size.height})',
          );
          final preloaded = PreloadedBanner(
            ad: ad as BannerAd,
            size: size,
            loadedAt: DateTime.now(),
          );
          _preloadedBanners[placementId] = preloaded;
          _loadingCompleters.remove(placementId);
          _retryAttempts[placementId] = 0;
          if (!completer.isCompleted) {
            completer.complete(preloaded);
          }
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint(
            '[AdService] Banner ad failed to load for "$placementId" (${size.width}x${size.height}): ${error.message} (code: ${error.code})',
          );
          ad.dispose();

          // If fallback size is available and primary size failed (e.g. largeBanner has low fill),
          // automatically attempt the fallback size (e.g. standard banner)
          if (fallbackSize != null && fallbackSize != size) {
            debugPrint(
              '[AdService] Attempting fallback banner size for "$placementId": (${fallbackSize.width}x${fallbackSize.height})',
            );
            _loadBannerInternal(
              placementId: placementId,
              size: fallbackSize,
              fallbackSize: null, // Don't loop fallback
              existingCompleter: completer,
            );
            return;
          }

          _loadingCompleters.remove(placementId);
          if (!completer.isCompleted) {
            completer.complete(null);
          }

          // Smart exponential retry
          _scheduleSmartRetry(placementId, size, fallbackSize);
        },
      ),
    );

    bannerAd.load();
  }

  void _scheduleSmartRetry(
    String placementId,
    AdSize size,
    AdSize? fallbackSize,
  ) {
    final attempts = (_retryAttempts[placementId] ?? 0) + 1;
    _retryAttempts[placementId] = attempts;

    // Retry after 5s, 10s, max 20s
    final delaySeconds = attempts == 1 ? 5 : (attempts == 2 ? 10 : 20);
    debugPrint(
      '[AdService] Scheduling retry for "$placementId" in ${delaySeconds}s (attempt #$attempts)',
    );

    _cooldownTimers[placementId]?.cancel();
    _cooldownTimers[placementId] = Timer(Duration(seconds: delaySeconds), () {
      preloadBanner(
        placementId: placementId,
        size: size,
        fallbackSize: fallbackSize,
      );
    });
  }

  /// Claims an existing preloaded banner or waits for one to complete loading.
  Future<PreloadedBanner?> acquireBanner({
    required String placementId,
    AdSize size = AdSize.banner,
    AdSize? fallbackSize,
  }) async {
    // 1. If an ad is already preloaded and ready, return immediately (0ms latency!)
    if (_preloadedBanners.containsKey(placementId)) {
      final banner = _preloadedBanners.remove(placementId);
      debugPrint(
        '[AdService] Providing preloaded banner immediately for "$placementId"',
      );
      return banner;
    }

    // 2. If an ad is actively loading, await its completion
    if (_loadingCompleters.containsKey(placementId)) {
      debugPrint(
        '[AdService] Banner for "$placementId" is currently loading. Awaiting completion...',
      );
      final result = await _loadingCompleters[placementId]!.future;
      _preloadedBanners.remove(placementId);
      return result;
    }

    // 3. Neither preloaded nor loading: trigger load and await result
    preloadBanner(
      placementId: placementId,
      size: size,
      fallbackSize: fallbackSize,
    );

    if (_loadingCompleters.containsKey(placementId)) {
      final result = await _loadingCompleters[placementId]!.future;
      _preloadedBanners.remove(placementId);
      return result;
    }

    return _preloadedBanners.remove(placementId);
  }

  /// Called when a banner widget is unmounted/disposed.
  /// Schedules preloading of the NEXT banner ad for that placement after a safe cooldown.
  void onBannerDisposed(
    String placementId, {
    AdSize size = AdSize.banner,
    AdSize? fallbackSize,
  }) {
    debugPrint(
      '[AdService] Banner for "$placementId" disposed. Scheduling next preload after cooldown.',
    );
    _cooldownTimers[placementId]?.cancel();
    // Wait a safe 6-second cooldown so AdMob's rate limiter does not flag rapid consecutive requests
    _cooldownTimers[placementId] = Timer(const Duration(seconds: 6), () {
      preloadBanner(
        placementId: placementId,
        size: size,
        fallbackSize: fallbackSize,
      );
    });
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
          DateTime.now().difference(pausedTime).inSeconds >= 30) {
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

    // Clean up all banner timers and preloaded banners
    for (final timer in _cooldownTimers.values) {
      timer.cancel();
    }
    _cooldownTimers.clear();

    for (final preloaded in _preloadedBanners.values) {
      preloaded.ad.dispose();
    }
    _preloadedBanners.clear();
    _loadingCompleters.clear();
  }
}

class PreloadedBanner {
  final BannerAd ad;
  final AdSize size;
  final DateTime loadedAt;

  PreloadedBanner({
    required this.ad,
    required this.size,
    required this.loadedAt,
  });
}

