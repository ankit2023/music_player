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

final GetIt sl = GetIt.instance;

abstract final class DiInjector {
  static Future<void> initMain() async {
    // 1. SharedPreferences & Hive Storage
    final sharedPreferences = await SharedPreferences.getInstance();
    sl.registerLazySingleton<SharedPreferences>(() => sharedPreferences);

    final storageService = await StorageService.init();
    sl.registerSingleton<StorageService>(storageService);

    // 2. Audio Service Handler for Foreground / Background playback
    final audioHandler = await AudioService.init(
      builder: () => AudioPlayerHandler(),
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'com.music_player.channel.audio',
        androidNotificationChannelName: 'Music Playback',
        androidNotificationChannelDescription:
            'Active background and foreground audio playback',
        androidNotificationOngoing: true,
        androidStopForegroundOnPause: true,
        androidNotificationIcon: 'mipmap/ic_launcher',
        androidShowNotificationBadge: true,
      ),
    );
    sl.registerSingleton<AudioPlayerHandler>(audioHandler);

    // 3. Services & Platform Channels
    sl.registerLazySingleton<PreferenceService>(
      () => PreferenceService(sl<SharedPreferences>()),
    );
    sl.registerLazySingleton<AudioQueryChannel>(
      () => const AudioQueryChannel(),
    );

    // 4. Repositories
    sl.registerLazySingleton<AudioRepository>(
      () => AudioRepositoryImpl(sl<AudioQueryChannel>()),
    );

    // 5. Global Blocs / Cubits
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
      () => PlaylistCubit(
        sl<StorageService>(),
        sl<PreferenceService>(),
      ),
    );
  }
}