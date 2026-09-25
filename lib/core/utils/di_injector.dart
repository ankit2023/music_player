import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/native/audio_query_channel.dart';
import '../../data/repositories/audio_repository.dart';
import '../../data/repositories/audio_repository_impl.dart';
import '../../data/services/preference_service.dart';
import '../../logic/audio/audio_library_cubit.dart';
import '../../logic/theme/theme_cubit.dart';

final GetIt sl = GetIt.instance;

abstract final class DiInjector {
  static Future<void> initMain() async {
    // 1. SharedPreferences
    final sharedPreferences = await SharedPreferences.getInstance();
    sl.registerLazySingleton<SharedPreferences>(() => sharedPreferences);

    // 2. Services & Platform Channels
    sl.registerLazySingleton<PreferenceService>(
      () => PreferenceService(sl<SharedPreferences>()),
    );
    sl.registerLazySingleton<AudioQueryChannel>(
      () => const AudioQueryChannel(),
    );

    // 3. Repositories
    sl.registerLazySingleton<AudioRepository>(
      () => AudioRepositoryImpl(sl<AudioQueryChannel>()),
    );

    // 4. Global Blocs / Cubits as Singletons
    sl.registerLazySingleton<ThemeCubit>(
      () => ThemeCubit(sl<PreferenceService>()),
    );
    sl.registerLazySingleton<AudioLibraryCubit>(
      () => AudioLibraryCubit(
        sl<AudioRepository>(),
        sl<PreferenceService>(),
      ),
    );
  }
}