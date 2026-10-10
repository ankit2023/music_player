import 'package:flutter/foundation.dart';

/// Centralized AdMob configuration and Ad Unit IDs.
///
/// Holds both production and test Ad Unit IDs. During development/debug mode,
/// Google test IDs are served to protect against AdMob invalid traffic policy strikes.
class AdConfig {
  AdConfig._();

  /// Flag indicating whether test ads should be served.
  /// Defaults to [kDebugMode].
  static bool isDebug = kDebugMode;

  // ---------------------------------------------------------------------------
  // Google AdMob App ID
  // ---------------------------------------------------------------------------
  static const String appId = 'ca-app-pub-6431086869827222~3893701219';

  // ---------------------------------------------------------------------------
  // Production Ad Unit IDs
  // ---------------------------------------------------------------------------
  static const String prodAppOpenAdUnitId =
      'ca-app-pub-6431086869827222/3120482694';
  static const String prodBannerAdUnitId =
      'ca-app-pub-6431086869827222/9317349676';
  static const String prodSongDetailsBannerAdUnitId =
      'ca-app-pub-6431086869827222/8279324506';

  // ---------------------------------------------------------------------------
  // Official Google AdMob Test Ad Unit IDs (Android)
  // ---------------------------------------------------------------------------
  static const String testAppOpenAdUnitId =
      'ca-app-pub-3940256099942544/9257395921';
  static const String testBannerAdUnitId =
      'ca-app-pub-3940256099942544/6300978111';

  // ---------------------------------------------------------------------------
  // Active Ad Unit ID Getters (Switches between Test and Prod)
  // ---------------------------------------------------------------------------
  static String get appOpenAdUnitId =>
      isDebug ? testAppOpenAdUnitId : prodAppOpenAdUnitId;

  static String get bannerAdUnitId =>
      isDebug ? testBannerAdUnitId : prodBannerAdUnitId;

  static String get songDetailsBannerAdUnitId =>
      isDebug ? testBannerAdUnitId : prodSongDetailsBannerAdUnitId;

  // ---------------------------------------------------------------------------
  // Policy & Timing Configurations
  // ---------------------------------------------------------------------------
  /// Maximum age for a loaded App Open Ad before it expires (4 hours per AdMob docs).
  static const Duration appOpenAdMaxAge = Duration(hours: 4);

  /// Cooldown between consecutive App Open ads.
  static const Duration appOpenCooldown = Duration(seconds: 5);

  /// Minimum duration the app must have been minimized in the background (30 minutes)
  /// before another App Open ad is permitted upon resuming.
  /// Prevents annoying users who switch apps or minimize briefly, ensuring UX and AdMob compliance.
  static const Duration appOpenBackgroundThreshold = Duration(minutes: 30);
}
