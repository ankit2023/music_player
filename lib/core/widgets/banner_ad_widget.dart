import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../ads/ad_config.dart';

/// A lightweight, policy-compliant Banner Ad Widget.
///
/// Uses the exact requested ad size (defaults to standard [AdSize.banner] at 50dp height,
/// or [AdSize.largeBanner] at 100dp height on Song Details).
/// Takes strictly the required height with zero extra padding or wasted vertical space.
class BannerAdWidget extends StatefulWidget {
  const BannerAdWidget({
    super.key,
    this.placementId,
    this.adSize = AdSize.banner,
    this.fallbackSize,
    this.margin,
  });

  /// Identifier for logging and diagnostics (e.g. 'main_bottom', 'song_details').
  final String? placementId;

  /// Requested banner ad size. Defaults to standard [AdSize.banner] (320x50).
  final AdSize adSize;

  /// Optional fallback size if primary size fails.
  final AdSize? fallbackSize;

  /// Optional margin around the banner container.
  final EdgeInsets? margin;

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> {
  BannerAd? _bannerAd;
  bool _isLoaded = false;
  bool _hasRequested = false;

  String get _placement => widget.placementId ?? 'default_banner';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_hasRequested) {
      _loadBanner();
    }
  }

  Future<void> _loadBanner() async {
    _hasRequested = true;

    // Clean up any existing ad before requesting a new one
    await _bannerAd?.dispose();
    _bannerAd = null;
    if (mounted) {
      setState(() {
        _isLoaded = false;
      });
    }

    final targetSize = widget.adSize;

    final ad = BannerAd(
      adUnitId: AdConfig.bannerAdUnitId,
      size: targetSize,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (loadedAd) {
          if (!mounted) {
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
          debugPrint(
            '[BannerAdWidget] Banner failed to load for "$_placement": '
            '${error.message} (code: ${error.code})',
          );
          failedAd.dispose();
          if (mounted) {
            setState(() {
              _bannerAd = null;
              _isLoaded = false;
            });
          }
        },
      ),
    );

    _bannerAd = ad;
    await ad.load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    _bannerAd = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isLoaded || _bannerAd == null) {
      return const SizedBox.shrink();
    }

    final double bannerHeight = widget.adSize.height.toDouble();
    final double bannerWidth = widget.adSize.width.toDouble();

    return Container(
      margin: widget.margin,
      alignment: Alignment.center,
      width: double.infinity,
      height: bannerHeight,
      child: SizedBox(
        width: bannerWidth,
        height: bannerHeight,
        child: AdWidget(ad: _bannerAd!),
      ),
    );
  }
}
