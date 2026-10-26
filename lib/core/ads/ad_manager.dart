import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

abstract final class AdManager {
  static bool isDebug = kDebugMode;

  static const String prodHomeScreenBannerId =
      'ca-app-pub-6431086869827222/9317349676';
  static const String prodSongDetailsScreenBannerId =
      'ca-app-pub-6431086869827222/8279324506';
  static const String prodIntroScreenBannerId =
      'ca-app-pub-6431086869827222/7890992449';
  static const String prodPermissionScreenBannerId =
      'ca-app-pub-6431086869827222/3785980498';

  static const String testBannerIdAndroid =
      'ca-app-pub-3940256099942544/6300978111';

  static String get homeBannerAdUnitId {
    return isDebug ? testBannerIdAndroid : prodHomeScreenBannerId;
  }

  static String get songDetailsBannerAdUnitId {
    return isDebug ? testBannerIdAndroid : prodSongDetailsScreenBannerId;
  }

  static String get introBannerAdUnitId {
    return isDebug ? testBannerIdAndroid : prodIntroScreenBannerId;
  }

  static String get permissionBannerAdUnitId {
    return isDebug ? testBannerIdAndroid : prodPermissionScreenBannerId;
  }

  static const AdSize songDetailsBannerSize = AdSize.largeBanner;
  static const AdSize introBannerSize = AdSize.largeBanner;
  static const AdSize permissionBannerSize = AdSize.largeBanner;
  static const AdSize baseLayoutBannerSize = AdSize.banner;
  static const AdSize homeBannerSize = AdSize.banner;

  static const int refreshIntervalSeconds = 45;

  static const int initialErrorCooldownSeconds = 30;

  static const int maxErrorCooldownSeconds = 120;

  static bool _isInitialized = false;
  static bool get isInitialized => _isInitialized;
  static InitializationStatus? _initializationStatus;
  static InitializationStatus? get initializationStatus =>
      _initializationStatus;

  static Future<InitializationStatus> initialize() async {
    if (_isInitialized && _initializationStatus != null) {
      return _initializationStatus!;
    }

    try {
      final status = await MobileAds.instance.initialize();
      _isInitialized = true;
      _initializationStatus = status;
      debugPrint('[AdManager] Google Mobile Ads initialized successfully.');
      return status;
    } catch (e) {
      debugPrint('[AdManager] Error initializing Google Mobile Ads: $e');
      rethrow;
    }
  }

  static AdRequest createAdRequest() => const AdRequest();
}
