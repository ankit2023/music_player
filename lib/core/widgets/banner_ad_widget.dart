import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../services/ad_service.dart';
import '../utils/di_injector.dart';

class BannerAdWidget extends StatefulWidget {
  final AdSize? adSize;
  final EdgeInsetsGeometry? margin;

  const BannerAdWidget({super.key, this.adSize, this.margin});

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> {
  late final AdService _adService;
  BannerAd? _bannerAd;
  bool _isLoaded = false;
  Timer? _retryTimer;
  Orientation? _lastOrientation;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _adService = sl<AdService>();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final orientation = MediaQuery.of(context).orientation;
    if (_lastOrientation != orientation) {
      _lastOrientation = orientation;
      _loadBannerAd();
    }
  }

  Future<void> _loadBannerAd() async {
    if (!mounted || _isLoading) return;
    _isLoading = true;

    AdSize size = widget.adSize ?? AdSize.banner;
    if (widget.adSize == null && mounted) {
      final width = MediaQuery.of(context).size.width.truncate();
      final adaptiveSize =
          await AdSize.getLargeAnchoredAdaptiveBannerAdSize(width);
      if (adaptiveSize != null) {
        size = adaptiveSize;
      }
    }

    if (!mounted) {
      _isLoading = false;
      return;
    }

    await _bannerAd?.dispose();
    _bannerAd = null;

    final adUnitId = AdService.bannerAdUnitId;
    final ad = _adService.createBannerAd(
      size: size,
      onAdLoaded: (banner) {
        debugPrint(
          '[BannerAdWidget] BannerAd loaded successfully ($adUnitId, size: ${banner.size.width}x${banner.size.height})',
        );
        if (mounted) {
          setState(() {
            _bannerAd = banner;
            _isLoaded = true;
            _isLoading = false;
          });
        }
      },
      onAdFailedToLoad: (banner, error) {
        debugPrint(
          '[BannerAdWidget] Failed to load banner ad ($adUnitId): ${error.message} (code: ${error.code})',
        );
        if (error.code == 3) {
          debugPrint(
            '[BannerAdWidget] Hint: Code 3 = NO_FILL. Often caused by: (1) Ad unit created within last 24-48h, (2) App not linked to Google Play Store in AdMob Console, (3) High eCPM floor, or (4) Testing without test device configuration.',
          );
        }
        banner.dispose();
        if (mounted) {
          setState(() {
            _bannerAd = null;
            _isLoaded = false;
            _isLoading = false;
          });

          // Prevent infinite rapid retry loop: wait 30 seconds before retrying
          _retryTimer?.cancel();
          _retryTimer = Timer(const Duration(seconds: 30), () {
            if (mounted) {
              _loadBannerAd();
            }
          });
        }
      },
    );

    _bannerAd = ad;
    await ad.load();
  }

  @override
  void dispose() {
    _retryTimer?.cancel();
    _retryTimer = null;
    _bannerAd?.dispose();
    _bannerAd = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isLoaded || _bannerAd == null) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: widget.margin,
      alignment: Alignment.center,
      width: double.infinity,
      height: _bannerAd!.size.height.toDouble(),
      child: SizedBox(
        width: _bannerAd!.size.width.toDouble(),
        height: _bannerAd!.size.height.toDouble(),
        child: AdWidget(ad: _bannerAd!),
      ),
    );
  }
}
