import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'config/routes/app_router.dart';
import 'config/routes/app_routes.dart';
import 'config/theme/app_theme.dart';
import 'core/constants/app_constants.dart';
import 'core/services/ad_service.dart';
import 'core/utils/di_injector.dart';
import 'data/repositories/audio_repository.dart';
import 'logic/audio/audio_library_cubit.dart';
import 'logic/audio/audio_player_handler.dart';
import 'logic/playlist/playlist_cubit.dart';
import 'logic/theme/theme_cubit.dart';
import 'logic/theme/theme_state.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DiInjector.initMain();
  sl<AudioLibraryCubit>().init();
  sl<PlaylistCubit>().loadPlaylists();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();
    _initExternalAudioIntentHandler();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      sl<AdService>().showAppOpenAd(isAppLaunch: true);
    });
  }

  void _initExternalAudioIntentHandler() async {
    final audioRepo = sl<AudioRepository>();

    // 1. Check if launched directly with an audio file intent from file explorer
    final initialUri = await audioRepo.getInitialAudioUri();
    if (initialUri != null && initialUri.isNotEmpty) {
      _playExternalUri(initialUri);
    }

    // 2. Listen for incoming audio files while app is in memory
    audioRepo.setIncomingAudioListener((uri) {
      _playExternalUri(uri);
    });
  }

  Future<void> _playExternalUri(String uri) async {
    try {
      final audioRepo = sl<AudioRepository>();
      final song = await audioRepo.resolveExternalAudioUri(uri);
      if (song != null) {
        final audioHandler = sl<AudioPlayerHandler>();
        await audioHandler.playSong(song);
        final navContext =
            AppRouter.router.routerDelegate.navigatorKey.currentContext;
        if (navContext != null && navContext.mounted) {
          navContext.goToSongDetails(song);
        }
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<ThemeCubit>.value(value: sl<ThemeCubit>()),
        BlocProvider<AudioLibraryCubit>.value(value: sl<AudioLibraryCubit>()),
        BlocProvider<PlaylistCubit>.value(value: sl<PlaylistCubit>()),
      ],
      child: ScreenUtilInit(
        designSize: const Size(390, 844),
        minTextAdapt: true,
        splitScreenMode: true,
        builder: (context, child) {
          return BlocBuilder<ThemeCubit, ThemeState>(
            builder: (context, themeState) {
              return MaterialApp.router(
                title: AppConstants.appName,
                debugShowCheckedModeBanner: false,
                themeMode: themeState.themeMode,
                theme: AppTheme.getTheme(
                  isDark: false,
                  primaryColor: themeState.primaryColor,
                ),
                darkTheme: AppTheme.getTheme(
                  isDark: true,
                  primaryColor: themeState.primaryColor,
                ),
                routerConfig: AppRouter.router,
              );
            },
          );
        },
      ),
    );
  }
}
