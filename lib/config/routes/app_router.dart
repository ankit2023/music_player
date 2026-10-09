import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/layout/main_wrapper.dart';
import '../../core/native/audio_query_channel.dart';
import '../../core/utils/di_injector.dart';
import '../../data/models/playlist_model.dart';
import '../../data/models/song_model.dart';
import '../../data/repositories/audio_repository.dart';
import '../../data/services/preference_service.dart';
import '../../logic/audio/audio_library_cubit.dart';
import '../../logic/audio/audio_library_state.dart';
import '../../screens/home/home_screen.dart';
import '../../screens/onboarding/onboarding_screen.dart';
import '../../screens/permission/permission_screen.dart';
import '../../screens/playlist/playlist_screen.dart';
import '../../screens/playlist/playlist_songs_screen.dart';
import '../../screens/saved/saved_screen.dart';
import '../../screens/settings/settings_screen.dart';
import '../../screens/song_details/song_details_screen.dart';
import 'app_routes.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'root',
);

class GoRouterRefreshStream extends ChangeNotifier {
  late final StreamSubscription<dynamic> _subscription;

  GoRouterRefreshStream(Stream<dynamic> stream) {
    notifyListeners();
    _subscription = stream.asBroadcastStream().listen((_) => notifyListeners());
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

abstract final class AppRouter {
  static final RouteObserver<ModalRoute<void>> routeObserver =
      RouteObserver<ModalRoute<void>>();

  static final GoRouter router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    observers: [routeObserver],
    initialLocation: AppRoute.home.path,
    refreshListenable: GoRouterRefreshStream(sl<AudioLibraryCubit>().stream),
    redirect: (BuildContext context, GoRouterState state) async {
      final loc = state.matchedLocation;
      final prefService = sl<PreferenceService>();
      final isFirstTime = prefService.isFirstTime();

      // 1. Onboarding check
      if (isFirstTime) {
        if (loc == AppRoute.onboarding.path) return null;
        return AppRoute.onboarding.path;
      }

      // 2. Storage permission check
      final cubit = sl<AudioLibraryCubit>();
      final cubitStatus = cubit.state.status;

      bool isGranted;
      if (cubitStatus == AudioLibraryStatus.loaded) {
        isGranted = true;
      } else if (cubitStatus == AudioLibraryStatus.permissionRequired ||
          cubitStatus == AudioLibraryStatus.permissionPermanentlyDenied) {
        isGranted = false;
      } else {
        final perm = await sl<AudioRepository>().checkPermission();
        isGranted = (perm == AudioPermissionStatus.granted);
      }

      final isAtPermission = (loc == AppRoute.permission.path);
      final isAtOnboarding = (loc == AppRoute.onboarding.path);

      if (!isGranted) {
        // If permission is denied or not given, open permission screen
        if (!isAtPermission) {
          return AppRoute.permission.path;
        }
        return null;
      }

      // If permission is already granted, avoid remaining on permission/onboarding screens
      if (isAtPermission || isAtOnboarding) {
        return AppRoute.home.path;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoute.onboarding.path,
        name: AppRoute.onboarding.name,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoute.permission.path,
        name: AppRoute.permission.name,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const PermissionScreen(),
      ),
      GoRoute(
        path: AppRoute.playlistSongs.path,
        name: AppRoute.playlistSongs.name,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final extra = state.extra;
          Map<String, dynamic>? extraMap;
          PlaylistModel? playlist;
          if (extra is PlaylistModel) {
            playlist = extra;
          } else if (extra is Map<String, dynamic>) {
            extraMap = extra;
          }

          final q = state.uri.queryParameters;
          return PlaylistSongsScreen(
            playlistId: q['id'],
            name: q['name'],
            description: q['description'],
            extraData: extraMap,
            playlist: playlist,
          );
        },
      ),
      GoRoute(
        path: AppRoute.songDetails.path,
        name: AppRoute.songDetails.name,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final extra = state.extra;
          SongModel? song;
          if (extra is SongModel) {
            song = extra;
          } else if (extra is Map<String, dynamic>) {
            try {
              song = SongModel.fromJson(extra);
            } catch (_) {}
          }

          final q = state.uri.queryParameters;
          return SongDetailsScreen(
            songId: q['id'],
            title: q['title'],
            artist: q['artist'],
            album: q['album'],
            duration: q['duration'],
            durationInSeconds: int.tryParse(q['durationInSeconds'] ?? ''),
            path: q['path'],
            contentUri: q['contentUri'],
            albumArtUri: q['albumArtUri'],
            size: q['size'],
            bitrate: q['bitrate'],
            format: q['format'],
            song: song,
          );
        },
      ),

      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainWrapper(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoute.home.path,
                name: AppRoute.home.name,
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),

          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoute.saved.path,
                name: AppRoute.saved.name,
                builder: (context, state) => const SavedScreen(),
              ),
            ],
          ),

          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoute.playlist.path,
                name: AppRoute.playlist.name,
                builder: (context, state) => const PlaylistScreen(),
              ),
            ],
          ),

          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoute.settings.path,
                name: AppRoute.settings.name,
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
