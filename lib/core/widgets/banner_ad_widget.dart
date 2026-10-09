import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../services/ad_service.dart';
import '../utils/di_injector.dart';

class BannerAdWidget extends StatefulWidget {
  const BannerAdWidget({
    super.key,
    this.placementId,
    this.adSize = AdSize.banner,
    this.fallbackSize,
    this.margin,
  });

  /// Unique placement identifier (e.g., 'song_details', 'main_bottom', 'playlist_songs')
  /// Used for intelligent preloading, caching, and request pacing.
  final String? placementId;

  /// Primary desired ad size (e.g., AdSize.largeBanner or AdSize.banner)
  final AdSize adSize;

  /// Optional fallback size if primary size has low fill (e.g. AdSize.banner if largeBanner fails)
  final AdSize? fallbackSize;

  final EdgeInsets? margin;

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> {
  late final AdService _adService;
  BannerAd? _bannerAd;
  AdSize? _actualSize;
  bool _isLoaded = false;
  bool _isLoading = false;
  Orientation? _lastOrientation;

  String get _placement => widget.placementId ?? 'default_banner';

  @override
  void initState() {
    super.initState();
    _adService = sl<AdService>();
    _acquireAd();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final orientation = MediaQuery.of(context).orientation;
    if (_lastOrientation != null && _lastOrientation != orientation) {
      _lastOrientation = orientation;
      // Orientation actually flipped while on screen: reload
      _reloadAd();
    } else {
      _lastOrientation ??= orientation;
    }
  }

  Future<void> _acquireAd() async {
    if (!mounted || _isLoading) return;
    _isLoading = true;

    try {
      final preloaded = await _adService.acquireBanner(
        placementId: _placement,
        size: widget.adSize,
        fallbackSize: widget.fallbackSize,
      );

      if (!mounted) {
        // Widget unmounted while ad was loading
        preloaded?.ad.dispose();
        _adService.onBannerDisposed(
          _placement,
          size: widget.adSize,
          fallbackSize: widget.fallbackSize,
        );
        return;
      }

      if (preloaded != null) {
        setState(() {
          _bannerAd = preloaded.ad;
          _actualSize = preloaded.size;
          _isLoaded = true;
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoaded = false;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('[BannerAdWidget] Error acquiring banner for $_placement: $e');
      if (mounted) {
        setState(() {
          _isLoaded = false;
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _reloadAd() async {
    await _bannerAd?.dispose();
    _bannerAd = null;
    if (mounted) {
      setState(() {
        _isLoaded = false;
      });
    }
    await _acquireAd();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    _bannerAd = null;
    _adService.onBannerDisposed(
      _placement,
      size: widget.adSize,
      fallbackSize: widget.fallbackSize,
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isLoaded || _bannerAd == null) {
      return const SizedBox.shrink();
    }

    final displaySize = _actualSize ?? widget.adSize;
    return Container(
      margin: widget.margin,
      alignment: Alignment.center,
      width: double.infinity,
      height: displaySize.height.toDouble(),
      child: SizedBox(
        width: displaySize.width.toDouble(),
        height: displaySize.height.toDouble(),
        child: AdWidget(ad: _bannerAd!),
      ),
    );
  }
}
