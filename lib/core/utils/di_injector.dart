import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/services/preference_service.dart';
import '../../logic/theme/theme_cubit.dart';

final GetIt sl = GetIt.instance;

abstract final class DiInjector {
  static Future<void> initMain() async {
    // 1. SharedPreferences
    final sharedPreferences = await SharedPreferences.getInstance();
    sl.registerLazySingleton<SharedPreferences>(() => sharedPreferences);

    // 2. Services
    sl.registerLazySingleton<PreferenceService>(
      () => PreferenceService(sl<SharedPreferences>()),
    );

    // 3. Global Blocs / Cubits as Singletons
    sl.registerLazySingleton<ThemeCubit>(
      () => ThemeCubit(sl<PreferenceService>()),
    );
  }
}