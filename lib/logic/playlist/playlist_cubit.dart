import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/models/playlist_model.dart';
import '../../data/models/song_model.dart';
import '../../data/services/preference_service.dart';
import '../../data/services/storage_service.dart';
import 'playlist_state.dart';

class PlaylistCubit extends Cubit<PlaylistState> {
  final StorageService _storageService;
  final PreferenceService _preferenceService;

  PlaylistCubit(this._storageService, this._preferenceService)
      : super(const PlaylistState()) {
    loadPlaylists();
  }

  void loadPlaylists() {
    emit(state.copyWith(status: PlaylistStatus.loading));
    try {
      var savedPlaylists = _storageService.getPlaylists();

      // Fallback to SharedPreferences if Hive was empty
      if (savedPlaylists.isEmpty) {
        final prefJson = _preferenceService.getPlaylistsJson();
        if (prefJson != null && prefJson.isNotEmpty) {
          try {
            final List<dynamic> list = jsonDecode(prefJson);
            savedPlaylists = list
                .map((item) => PlaylistModel.fromJson(
                    Map<String, dynamic>.from(item as Map)))
                .toList();
            _storageService.savePlaylists(savedPlaylists);
          } catch (_) {}
        }
      }

      emit(state.copyWith(
        status: PlaylistStatus.loaded,
        playlists: savedPlaylists,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: PlaylistStatus.error,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> _persistPlaylists(List<PlaylistModel> playlists) async {
    await _storageService.savePlaylists(playlists);
    try {
      final jsonStr = jsonEncode(playlists.map((p) => p.toJson()).toList());
      await _preferenceService.savePlaylistsJson(jsonStr);
    } catch (_) {}
  }

  Future<void> createPlaylist(
    String name,
    List<Color> colors, {
    List<SongModel>? initialSongs,
  }) async {
    final cleanName = name.trim().isNotEmpty ? name.trim() : 'My Playlist';
    final newPlaylist = PlaylistModel(
      id: 'p_${DateTime.now().millisecondsSinceEpoch}',
      name: cleanName,
      description: 'Custom playlist created by you.',
      gradientColors: colors,
      icon: Icons.album_rounded,
      songs: initialSongs ?? const [],
    );

    final updated = [newPlaylist, ...state.playlists];
    emit(state.copyWith(playlists: updated));
    await _persistPlaylists(updated);
  }

  Future<void> deletePlaylist(String playlistId) async {
    final updated = state.playlists.where((p) => p.id != playlistId).toList();
    emit(state.copyWith(playlists: updated));
    await _persistPlaylists(updated);
  }

  Future<void> addSongToPlaylist(String playlistId, SongModel song) async {
    await addSongsToPlaylist(playlistId, [song]);
  }

  Future<void> addSongsToPlaylist(
    String playlistId,
    List<SongModel> songsToAdd,
  ) async {
    if (songsToAdd.isEmpty) return;

    final updated = state.playlists.map((p) {
      if (p.id == playlistId) {
        final existing = List<SongModel>.from(p.songs);
        for (final song in songsToAdd) {
          final alreadyExists = existing.any((s) =>
              s.id == song.id || (s.path.isNotEmpty && s.path == song.path));
          if (!alreadyExists) {
            existing.add(song);
          }
        }
        return p.copyWith(songs: existing);
      }
      return p;
    }).toList();

    emit(state.copyWith(playlists: updated));
    await _persistPlaylists(updated);
  }

  Future<void> removeSongFromPlaylist(String playlistId, String songId) async {
    final updated = state.playlists.map((p) {
      if (p.id == playlistId) {
        final updatedSongs = p.songs.where((s) => s.id != songId).toList();
        return p.copyWith(songs: updatedSongs);
      }
      return p;
    }).toList();

    emit(state.copyWith(playlists: updated));
    await _persistPlaylists(updated);
  }
}
