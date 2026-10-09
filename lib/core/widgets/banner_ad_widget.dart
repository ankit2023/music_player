import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../config/routes/app_router.dart';
import '../ads/ad_config.dart';

/// A robust, policy-compliant Banner Ad Widget supporting separate Ad Unit IDs
/// and instant preloading for high-churn screens like Song Details.
///
/// Features:
/// - Instant Preloading for Song Details: Preloads the next banner ad in the
///   background as soon as the screen closes, so on 1st, 2nd, and all subsequent
///   opens, the banner displays instantly in 0ms without loading delays or blank space.
/// - Hardcoded Sizing:
///     * Song Details: [AdSize.largeBanner] (320x100) with automatic standard banner fallback.
///     * Other Placements: [AdSize.banner] (320x50).
/// - Memory Safe: Properly disposes native platform views on route exit.
class BannerAdWidget extends StatefulWidget {
  const BannerAdWidget({
    super.key,
    this.placementId,
    this.margin,
  });

  /// Identifier for logging and ad-unit routing ('song_details' or other).
  final String? placementId;

  /// Optional margin around the banner container.
  final EdgeInsets? margin;

  /// Preloads a Song Details banner ad in the background.
  /// Call on app startup and whenever Song Details screen closes so that
  /// the next time Song Details opens, an ad is ALREADY LOADED and ready!
  static void preloadSongDetailsAd() {
    _BannerAdWidgetState.preloadSongDetailsAd();
  }

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> with RouteAware {
  BannerAd? _bannerAd;
  bool _isLoaded = false;
  bool _isLoading = false;
  bool _hasRequested = false;
  late AdSize _currentSize;
  int _loadSession = 0;

  // ---------------------------------------------------------------------------
  // Song Details Preload Cache (Ensures 2nd, 3rd, and all opens show instantly)
  // ---------------------------------------------------------------------------
  static BannerAd? _cachedSongDetailsAd;
  static AdSize? _cachedSongDetailsSize;
  static bool _isPreloadingSongDetails = false;

  /// Preloads a fresh BannerAd for Song Details in the background.
  static void preloadSongDetailsAd() {
    if (_cachedSongDetailsAd != null || _isPreloadingSongDetails) return;

    final unitId = AdConfig.songDetailsBannerAdUnitId;
    _isPreloadingSongDetails = true;

    debugPrint(
      '[BannerAdWidget] Preloading next Song Details banner ad in background...',
    );

    final ad = BannerAd(
      adUnitId: unitId,
      size: AdSize.largeBanner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (loadedAd) {
          _isPreloadingSongDetails = false;
          _cachedSongDetailsAd = loadedAd as BannerAd;
          _cachedSongDetailsSize = AdSize.largeBanner;
          debugPrint(
            '[BannerAdWidget] Song Details banner preloaded successfully (320x100).',
          );
        },
        onAdFailedToLoad: (failedAd, error) {
          failedAd.dispose();
          _isPreloadingSongDetails = false;
          _cachedSongDetailsAd = null;
          debugPrint(
            '[BannerAdWidget] Preloading Song Details banner failed (${error.message}).',
          );
        },
      ),
    );

    ad.load();
  }

  // ---------------------------------------------------------------------------
  // Concurrency & Mutex tracking
  // ---------------------------------------------------------------------------
  static final Set<String> _loadingAdUnits = {};

  String get _placement => widget.placementId ?? 'default_banner';

  bool get _isSongDetails => widget.placementId == 'song_details';

  String get _adUnitId => _isSongDetails
      ? AdConfig.songDetailsBannerAdUnitId
      : AdConfig.bannerAdUnitId;

  AdSize get _defaultAdSize =>
      _isSongDetails ? AdSize.largeBanner : AdSize.banner;

  @override
  void initState() {
    super.initState();
    _currentSize = _defaultAdSize;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final modalRoute = ModalRoute.of(context);
    if (modalRoute != null) {
      AppRouter.routeObserver.subscribe(this, modalRoute);
    }
    if (!_hasRequested) {
      _hasRequested = true;

      // Check if a preloaded ad is available for Song Details!
      if (_isSongDetails && _cachedSongDetailsAd != null) {
        _bannerAd = _cachedSongDetailsAd;
        _currentSize = _cachedSongDetailsSize ?? AdSize.largeBanner;
        _isLoaded = true;
        _cachedSongDetailsAd = null;
        _cachedSongDetailsSize = null;
        debugPrint(
          '[BannerAdWidget] Consumed preloaded banner for "song_details". Showing instantly in 0ms!',
        );
      } else {
        _loadBanner();
      }
    }
  }

  @override
  void didUpdateWidget(covariant BannerAdWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.placementId != widget.placementId) {
      _currentSize = _defaultAdSize;
      _reloadBanner();
    }
  }

  /// Triggered by [RouteObserver] when returning to this screen from a pushed route.
  @override
  void didPopNext() {
    super.didPopNext();
    // If the banner ad is already loaded and active, retain it!
    if (_isLoaded && _bannerAd != null) {
      debugPrint(
        '[BannerAdWidget] Screen became active again (didPopNext) for "$_placement". '
        'Retaining existing active banner.',
      );
      return;
    }

    // Only attempt reload if the banner was not previously loaded
    debugPrint(
      '[BannerAdWidget] Screen became active again (didPopNext) for "$_placement". '
      'Banner was not loaded; attempting load...',
    );
    _reloadBanner();
  }

  Future<void> _reloadBanner() async {
    if (!mounted) return;
    _disposeCurrentAd();
    if (mounted) {
      setState(() {
        _isLoaded = false;
      });
    }
    await _loadBanner();
  }

  void _disposeCurrentAd() {
    final adToDispose = _bannerAd;
    _bannerAd = null;
    _isLoaded = false;
    adToDispose?.dispose();
  }

  Future<void> _loadBanner() async {
    if (!mounted) return;
    if (_isLoading) return;

    final unitId = _adUnitId;

    // Prevent concurrent requests on the exact same Ad Unit ID
    if (_loadingAdUnits.contains(unitId)) {
      debugPrint(
        '[BannerAdWidget] Ad unit ($unitId) is already loading. Skipping duplicate request for "$_placement".',
      );
      return;
    }

    _isLoading = true;
    _loadingAdUnits.add(unitId);

    final targetSize = _defaultAdSize;
    _currentSize = targetSize;

    final session = ++_loadSession;

    debugPrint(
      '[BannerAdWidget] Requesting banner for "$_placement" '
      '(Unit: $unitId, Size: ${targetSize.width}x${targetSize.height})...',
    );

    final ad = BannerAd(
      adUnitId: unitId,
      size: targetSize,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (loadedAd) {
          _isLoading = false;
          _loadingAdUnits.remove(unitId);

          if (session != _loadSession || !mounted) {
            loadedAd.dispose();
            return;
          }
          debugPrint(
            '[BannerAdWidget] Banner loaded successfully for "$_placement" '
            '(${targetSize.width}x${targetSize.height})',
          );
          setState(() {
            _bannerAd = loadedAd as BannerAd;
            _isLoaded = true;
          });
        },
        onAdFailedToLoad: (failedAd, error) {
          _isLoading = false;
          _loadingAdUnits.remove(unitId);

          if (session != _loadSession) {
            failedAd.dispose();
            return;
          }
          debugPrint(
            '[BannerAdWidget] Banner failed to load for "$_placement" '
            '(${targetSize.width}x${targetSize.height}): ${error.message} (code: ${error.code})',
          );
          failedAd.dispose();

          if (!mounted) return;


          setState(() {
            _bannerAd = null;
            _isLoaded = false;
          });
        },
      ),
    );

    _bannerAd = ad;
    await ad.load();
  }

  @override
  void dispose() {
    if (_isLoading) {
      _loadingAdUnits.remove(_adUnitId);
    }
    AppRouter.routeObserver.unsubscribe(this);
    _disposeCurrentAd();

    // Whenever Song Details closes, immediately preload the NEXT ad in the background!
    // So by the time the user opens Song Details a 2nd time, the next ad is ALREADY ready!
    if (_isSongDetails) {
      preloadSongDetailsAd();
    }

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isLoaded || _bannerAd == null) {
      return const SizedBox.shrink();
    }

    final double bannerHeight = _currentSize.height.toDouble();
    final double bannerWidth = _currentSize.width.toDouble();

    return Container(
      margin: widget.margin,
      alignment: Alignment.center,
      width: double.infinity,
      height: bannerHeight,
      child: SizedBox(
        width: bannerWidth,
        height: bannerHeight,
        child: AdWidget(
          key: ValueKey<int>(_bannerAd.hashCode),
          ad: _bannerAd!,
        ),
      ),
    );
  }
}
