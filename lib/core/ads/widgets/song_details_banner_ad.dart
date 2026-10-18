import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../song_details_ad_controller.dart';

/// Large Banner Ad Widget designed specifically for the Song Details Screen.
///
/// Features:
/// - Uses [SongDetailsAdController] to manage ad lifecycle and reuse loaded ads
///   across frequent screen transitions.
/// - Ad size: [AdSize.largeBanner] (320x100).
/// - Gracefully collapses when no ad is loaded to preserve aesthetic layout.
/// - Padded and themed to blend seamlessly with the dark/light audio player theme.
class SongDetailsBannerAd extends StatefulWidget {
  const SongDetailsBannerAd({super.key});

  @override
  State<SongDetailsBannerAd> createState() => _SongDetailsBannerAdState();
}

class _SongDetailsBannerAdState extends State<SongDetailsBannerAd> {
  final SongDetailsAdController _controller = SongDetailsAdController.instance;

  @override
  void initState() {
    super.initState();
    _controller.attachViewer();
  }

  @override
  void dispose() {
    _controller.detachViewer();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: _controller.isLoadedNotifier,
      builder: (context, isLoaded, _) {
        if (!isLoaded) {
          return const SizedBox.shrink();
        }

        return ValueListenableBuilder<BannerAd?>(
          valueListenable: _controller.adNotifier,
          builder: (context, bannerAd, _) {
            if (bannerAd == null) {
              return const SizedBox.shrink();
            }

            final adWidth = bannerAd.size.width.toDouble();
            final adHeight = bannerAd.size.height.toDouble();

            return SizedBox(
              width: adWidth.w > 0 ? adWidth.w : 320.w,
              height: adHeight.h > 0 ? adHeight.h : 100.h,
              child: AdWidget(ad: bannerAd),
            );
          },
        );
      },
    );
  }
}
