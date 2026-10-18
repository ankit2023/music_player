import 'dart:async';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_manager.dart';

/// Specialized Banner Ad Controller for the Song Details Screen.
///
/// Problem Addressed:
/// When users frequently open/close the Song Details screen (or rapidly skip songs),
/// conventional implementations create and destroy BannerAd instances in rapid succession.
/// This causes Google Mobile Ads to return ERROR_CODE_NO_FILL (Error Code 3), throttles
/// the ad requests, and destroys the publisher's impression & fill rate.
///
/// Solution:
/// 1. Ad Caching: Keeps a warm, loaded BannerAd instance alive across screen transitions.
/// 2. Instant Zero-Latency Display: Re-entering the screen reuses the loaded ad immediately.
/// 3. Backoff Cooldown: Automatically enforces backoff upon Error Code 3 to prevent spam loops.
/// 4. Auto-Refresh: Periodically refreshes the banner every 45s while visible on screen,
///    steadily increasing legitimate impressions and revenue.
/// 5. App Lifecycle Awareness: Pauses refresh when app is in the background or screen is closed.
class SongDetailsAdController with WidgetsBindingObserver {
  SongDetailsAdController._internal() {
    WidgetsBinding.instance.addObserver(this);
  }

  static final SongDetailsAdController instance =
      SongDetailsAdController._internal();

  BannerAd? _currentAd;
  bool _isLoaded = false;
  bool _isLoading = false;

  DateTime? _lastLoadedAt;
  DateTime? _lastErrorAt;
  int _consecutiveErrors = 0;

  Timer? _refreshTimer;
  int _activeViewers = 0;

  /// Notifier broadcasting the active BannerAd instance
  final ValueNotifier<BannerAd?> adNotifier = ValueNotifier<BannerAd?>(null);

  /// Notifier broadcasting whether an ad is loaded and ready
  final ValueNotifier<bool> isLoadedNotifier = ValueNotifier<bool>(false);

  BannerAd? get currentAd => _currentAd;
  bool get isLoaded => _isLoaded;
  bool get isLoading => _isLoading;

  /// Called when a SongDetailsScreen mounts its banner widget.
  void attachViewer() {
    _activeViewers++;

    // If an ad is already loaded and fresh (< refresh interval), use it immediately!
    if (_isLoaded && _currentAd != null) {
      final age = _lastLoadedAt != null
          ? DateTime.now().difference(_lastLoadedAt!).inSeconds
          : 0;

      if (age >= AdManager.refreshIntervalSeconds) {
        // Stale ad, trigger background refresh
        _loadAd(isRefresh: true);
      }
    } else if (!_isLoading) {
      _loadAd();
    }

    _startRefreshTimer();
  }

  /// Called when a SongDetailsScreen unmounts its banner widget.
  void detachViewer() {
    _activeViewers = max(0, _activeViewers - 1);

    if (_activeViewers == 0) {
      // Pause refresh timer while no user is viewing the screen.
      // We purposefully DO NOT dispose _currentAd so it is instantly available
      // if the user opens the screen again moments later.
      _stopRefreshTimer();
    }
  }

  /// Start the 45-second auto-refresh timer while the screen is visible
  void _startRefreshTimer() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(
      const Duration(seconds: AdManager.refreshIntervalSeconds),
      (_) {
        if (_activeViewers > 0 && !_isLoading) {
          _loadAd(isRefresh: true);
        }
      },
    );
  }

  /// Stop the auto-refresh timer
  void _stopRefreshTimer() {
    _refreshTimer?.cancel();
    _refreshTimer = null;
  }

  /// Request a new BannerAd with rate-limiting and backoff protection
  void _loadAd({bool isRefresh = false}) {
    if (_isLoading) return;

    // Check backoff cooldown if there were consecutive errors
    if (_consecutiveErrors > 0 && _lastErrorAt != null) {
      final backoffSeconds = min(
        AdManager.initialErrorCooldownSeconds * (1 << (_consecutiveErrors - 1)),
        AdManager.maxErrorCooldownSeconds,
      );
      final elapsed = DateTime.now().difference(_lastErrorAt!).inSeconds;
      if (elapsed < backoffSeconds) {
        debugPrint(
          '[SongDetailsAdController] Cooldown active ($elapsed/${backoffSeconds}s). Skipping request to prevent Code 3 error.',
        );
        return;
      }
    }

    _isLoading = true;

    late BannerAd candidateAd;
    candidateAd = BannerAd(
      adUnitId: AdManager.songDetailsBannerAdUnitId,
      size: AdManager.songDetailsBannerSize, // AdSize.largeBanner (320x100)
      request: AdManager.createAdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (Ad ad) {
          debugPrint(
            '[SongDetailsAdController] Large banner ad loaded successfully (${candidateAd.adUnitId}).',
          );
          _consecutiveErrors = 0;
          _lastLoadedAt = DateTime.now();
          _isLoading = false;

          final oldAd = _currentAd;
          _currentAd = candidateAd;
          _isLoaded = true;

          // Notify listeners
          adNotifier.value = candidateAd;
          isLoadedNotifier.value = true;

          // Safely dispose the previous ad if replacing
          if (oldAd != null && oldAd != candidateAd) {
            oldAd.dispose();
          }
        },
        onAdFailedToLoad: (Ad ad, LoadAdError error) {
          debugPrint(
            '[SongDetailsAdController] Failed to load banner ad: [${error.code}] ${error.message}',
          );
          candidateAd.dispose();
          _isLoading = false;
          _consecutiveErrors++;
          _lastErrorAt = DateTime.now();

          // If we had a previously working ad and this was a background refresh, keep showing the old one!
          if (!isRefresh || _currentAd == null) {
            _isLoaded = false;
            isLoadedNotifier.value = false;
            adNotifier.value = null;
          }
        },
        onAdImpression: (Ad ad) {
          debugPrint('[SongDetailsAdController] Banner ad impression recorded.');
        },
      ),
    );

    candidateAd.load().catchError((error) {
      debugPrint('[SongDetailsAdController] Exception calling load(): $error');
      _isLoading = false;
      _consecutiveErrors++;
      _lastErrorAt = DateTime.now();
    });
  }

  /// App lifecycle handling: pause refresh when backgrounded, resume when active
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      _stopRefreshTimer();
    } else if (state == AppLifecycleState.resumed) {
      if (_activeViewers > 0) {
        _startRefreshTimer();
        // Check if ad expired while in background
        if (_lastLoadedAt == null ||
            DateTime.now().difference(_lastLoadedAt!).inSeconds >=
                AdManager.refreshIntervalSeconds) {
          _loadAd(isRefresh: true);
        }
      }
    }
  }

  /// Clean disposal
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopRefreshTimer();
    _currentAd?.dispose();
    _currentAd = null;
    _isLoaded = false;
    adNotifier.dispose();
    isLoadedNotifier.dispose();
  }
}
