import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/layout/main_wrapper.dart';
import '../../data/models/playlist_model.dart';
import '../../data/models/song_model.dart';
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

abstract final class AppRouter {
  static final GoRouter router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: AppRoute.home.path,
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
          final playlist = state.extra as PlaylistModel?;
          return PlaylistSongsScreen(playlist: playlist);
        },
      ),
      GoRoute(
        path: AppRoute.songDetails.path,
        name: AppRoute.songDetails.name,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final song = state.extra as SongModel?;
          return SongDetailsScreen(song: song);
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
