import 'package:audio_service/audio_service.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/native/audio_query_channel.dart';
import '../../data/repositories/audio_repository.dart';
import '../../data/repositories/audio_repository_impl.dart';
import '../../data/services/preference_service.dart';
import '../../data/services/storage_service.dart';
import '../../logic/audio/audio_library_cubit.dart';
import '../../logic/audio/audio_player_handler.dart';
import '../../logic/playlist/playlist_cubit.dart';
import '../../logic/theme/theme_cubit.dart';

import '../services/ad_service.dart';
import '../services/home_widget_service.dart';
import '../widgets/banner_ad_widget.dart';

final GetIt sl = GetIt.instance;

abstract final class DiInjector {
  static Future<void> initMain() async {
    final sharedPreferences = await SharedPreferences.getInstance();
    sl.registerLazySingleton<SharedPreferences>(() => sharedPreferences);

    final storageService = await StorageService.init();
    sl.registerSingleton<StorageService>(storageService);

    final audioHandler = await AudioService.init(
      builder: () => AudioPlayerHandler(),
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'com.music_player.channel.audio',
        androidNotificationChannelName: 'Music Playback',
        androidNotificationChannelDescription:
            'Active background and foreground audio playback',
        androidNotificationOngoing: false,
        androidStopForegroundOnPause: false,
        androidNotificationIcon: 'drawable/ic_stat_music',
        androidShowNotificationBadge: true,
        androidNotificationClickStartsActivity: true,
      ),
    );
    sl.registerSingleton<AudioPlayerHandler>(audioHandler);

    final preferenceService = PreferenceService(sharedPreferences);
    sl.registerSingleton<PreferenceService>(preferenceService);

    // Restore last played song so mini-player and home widget show preview immediately
    final lastPlayedSong = preferenceService.getLastPlayedSong();
    if (lastPlayedSong != null) {
      audioHandler.restoreSavedSong(lastPlayedSong);
    }

    final adService = AdService();
    await adService.init();
    sl.registerSingleton<AdService>(adService);
    BannerAdWidget.preloadSongDetailsAd();

    sl.registerLazySingleton<AudioQueryChannel>(
      () => const AudioQueryChannel(),
    );

    sl.registerLazySingleton<AudioRepository>(
      () => AudioRepositoryImpl(sl<AudioQueryChannel>()),
    );

    final homeWidgetService = HomeWidgetService(
      sl<AudioPlayerHandler>(),
      sl<AudioRepository>(),
    );
    sl.registerSingleton<HomeWidgetService>(homeWidgetService);

    sl.registerLazySingleton<ThemeCubit>(
      () => ThemeCubit(sl<PreferenceService>()),
    );
    sl.registerLazySingleton<AudioLibraryCubit>(
      () => AudioLibraryCubit(
        sl<AudioRepository>(),
        sl<PreferenceService>(),
        sl<StorageService>(),
      ),
    );
    sl.registerLazySingleton<PlaylistCubit>(
      () => PlaylistCubit(sl<StorageService>(), sl<PreferenceService>()),
    );
  }
}
