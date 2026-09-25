import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../data/models/playlist_model.dart';
import '../../data/models/song_model.dart';

enum AppRoute {
  home(name: 'home', path: '/'),
  saved(name: 'saved', path: '/saved'),
  playlist(name: 'playlist', path: '/playlist'),
  settings(name: 'settings', path: '/settings'),
  playlistSongs(name: 'playlist-songs', path: '/playlist-songs'),
  songDetails(name: 'song-details', path: '/song-details'),
  permission(name: 'permission', path: '/permission'),
  onboarding(name: 'onboarding', path: '/onboarding');

  const AppRoute({required this.name, required this.path});
  final String name;
  final String path;
}

extension NavigationContextExtensions on BuildContext {
  void goToHome() => goNamed(AppRoute.home.name);
  void goToSaved() => goNamed(AppRoute.saved.name);
  void goToPlaylist() => goNamed(AppRoute.playlist.name);
  void goToSettings() => goNamed(AppRoute.settings.name);

  void goToPlaylistSongs(PlaylistModel playlist) {
    pushNamed(
      AppRoute.playlistSongs.name,
      queryParameters: {
        'id': playlist.id,
        'name': playlist.name,
        'description': playlist.description,
      },
      extra: playlist.toJson(),
    );
  }

  void goToSongDetails(SongModel song) {
    pushNamed(
      AppRoute.songDetails.name,
      queryParameters: {
        'id': song.id,
        'title': song.title,
        'artist': song.artist,
        'album': song.album,
        'duration': song.duration,
        'durationInSeconds': song.durationInSeconds.toString(),
        if (song.path.isNotEmpty) 'path': song.path,
        if (song.contentUri != null && song.contentUri!.isNotEmpty)
          'contentUri': song.contentUri!,
        if (song.albumArtUri != null && song.albumArtUri!.isNotEmpty)
          'albumArtUri': song.albumArtUri!,
        'size': song.size,
        'bitrate': song.bitrate,
        'format': song.format,
      },
      extra: song.toJson(),
    );
  }

  void goToPermission() => pushNamed(AppRoute.permission.name);
  void goToOnboarding() => pushNamed(AppRoute.onboarding.name);

  void popBack() {
    if (canPop()) {
      pop();
    }
  }
}
