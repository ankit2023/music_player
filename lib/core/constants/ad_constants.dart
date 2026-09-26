import 'package:flutter/foundation.dart';

abstract final class AdConstants {
  static bool isDebug = kDebugMode;

  static const String appId = 'ca-app-pub-6431086869827222~3893701219';

  static const String _prodInterstitialAdUnitId =
      'ca-app-pub-6431086869827222/2335120880';
  static const String _prodBannerAdUnitId =
      'ca-app-pub-6431086869827222/9317349676';

  static const String _testInterstitialAdUnitId =
      'ca-app-pub-3940256099942544/1033173712';
  static const String _testBannerAdUnitId =
      'ca-app-pub-3940256099942544/6300978111';

  static String get interstitialAdUnitId =>
      isDebug ? _testInterstitialAdUnitId : _prodInterstitialAdUnitId;

  static String get bannerAdUnitId =>
      isDebug ? _testBannerAdUnitId : _prodBannerAdUnitId;
}
