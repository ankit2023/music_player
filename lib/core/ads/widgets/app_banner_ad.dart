import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../ad_manager.dart';

/// Universal Banner Ad widget that manages its own lifecycle,
/// auto-refresh, and Error Code 3 backoff.
class AppBannerAd extends StatefulWidget {
  final String adUnitId;
  final AdSize adSize;
  final EdgeInsetsGeometry? margin;
  final bool autoRefresh;

  const AppBannerAd({
    super.key,
    required this.adUnitId,
    required this.adSize,
    this.margin,
    this.autoRefresh = true,
  });

  /// Factory for Base Layout / MainWrapper screen banner (AdSize.banner: 320x50)
  factory AppBannerAd.baseLayout({Key? key, EdgeInsetsGeometry? margin}) {
    return AppBannerAd(
      key: key ?? const ValueKey('base_layout_banner_ad'),
      adUnitId: AdManager.homeBannerAdUnitId,
      adSize: AdManager.baseLayoutBannerSize,
      margin: margin,
    );
  }

  /// Factory for Intro / Onboarding screen banner (AdSize.largeBanner: 320x100)
  factory AppBannerAd.intro({Key? key, EdgeInsetsGeometry? margin}) {
    return AppBannerAd(
      key: key ?? const ValueKey('intro_banner_ad'),
      adUnitId: AdManager.introBannerAdUnitId,
      adSize: AdManager.introBannerSize,
      margin: margin,
    );
  }

  /// Factory for Permission screen banner (AdSize.largeBanner: 320x100)
  factory AppBannerAd.permission({Key? key, EdgeInsetsGeometry? margin}) {
    return AppBannerAd(
      key: key ?? const ValueKey('permission_banner_ad'),
      adUnitId: AdManager.permissionBannerAdUnitId,
      adSize: AdManager.permissionBannerSize,
      margin: margin,
    );
  }

  @override
  State<AppBannerAd> createState() => _AppBannerAdState();
}

class _AppBannerAdState extends State<AppBannerAd> with WidgetsBindingObserver {
  BannerAd? _bannerAd;
  bool _isLoaded = false;
  bool _isLoading = false;

  Timer? _refreshTimer;
  DateTime? _lastErrorAt;
  int _consecutiveErrors = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadBannerAd();
    if (widget.autoRefresh) {
      _startRefreshTimer();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _refreshTimer?.cancel();
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _refreshTimer?.cancel();
    } else if (state == AppLifecycleState.resumed && widget.autoRefresh) {
      _startRefreshTimer();
    }
  }

  void _startRefreshTimer() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(
      const Duration(seconds: AdManager.refreshIntervalSeconds),
      (_) {
        if (mounted && !_isLoading) {
          _loadBannerAd(isRefresh: true);
        }
      },
    );
  }

  void _loadBannerAd({bool isRefresh = false}) {
    if (_isLoading) return;

    // Exponential backoff check to avoid Code 3 spam
    if (_consecutiveErrors > 0 && _lastErrorAt != null) {
      final backoff = min(
        AdManager.initialErrorCooldownSeconds * (1 << (_consecutiveErrors - 1)),
        AdManager.maxErrorCooldownSeconds,
      );
      final elapsed = DateTime.now().difference(_lastErrorAt!).inSeconds;
      if (elapsed < backoff) {
        return;
      }
    }

    _isLoading = true;

    late BannerAd candidateAd;
    candidateAd = BannerAd(
      adUnitId: widget.adUnitId,
      size: widget.adSize,
      request: AdManager.createAdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (Ad ad) {
          if (!mounted) {
            candidateAd.dispose();
            return;
          }
          final oldAd = _bannerAd;
          setState(() {
            _bannerAd = candidateAd;
            _isLoaded = true;
            _isLoading = false;
            _consecutiveErrors = 0;
          });

          if (oldAd != null && oldAd != candidateAd) {
            oldAd.dispose();
          }
        },
        onAdFailedToLoad: (Ad ad, LoadAdError error) {
          debugPrint(
            '[AppBannerAd] Load failed for ${widget.adUnitId}: [${error.code}] ${error.message}',
          );
          candidateAd.dispose();
          if (!mounted) return;

          setState(() {
            _isLoading = false;
            _consecutiveErrors++;
            _lastErrorAt = DateTime.now();
            if (!isRefresh || _bannerAd == null) {
              _isLoaded = false;
            }
          });
        },
        onAdImpression: (Ad ad) {
          debugPrint('[AppBannerAd] Impression recorded: ${widget.adUnitId}');
        },
      ),
    );

    candidateAd.load().catchError((error) {
      debugPrint('[AppBannerAd] Exception during load: $error');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _consecutiveErrors++;
          _lastErrorAt = DateTime.now();
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_isLoaded || _bannerAd == null) {
      return const SizedBox.shrink();
    }

    final width = widget.adSize.width.toDouble();
    final height = widget.adSize.height.toDouble();

    return SizedBox(
      width: width > 0 ? width.w : 320.w,
      height: height > 0 ? height.h : 50.h,
      child: AdWidget(ad: _bannerAd!),
    );
  }
}
