import 'package:flutter/foundation.dart';

abstract final class AdConstants {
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

  // Physical developer device IDs registered for safe AdMob testing
  static const List<String> testDeviceIds = [
    'B96F83482691C2B437FF8BD039A19FAB',
  ];

  static String get interstitialAdUnitId =>
      isDebug ? testInterstitialAdUnitId : prodInterstitialAdUnitId;

  static String get bannerAdUnitId =>
      isDebug ? testBannerAdUnitId : prodBannerAdUnitId;
}
