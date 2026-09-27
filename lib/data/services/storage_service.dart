import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/playlist_model.dart';
import '../models/song_model.dart';

class StorageService {
  static const String _playlistsBoxName = 'soundwave_playlists_box';
  static const String _favoritesBoxName = 'soundwave_favorites_box';
  static const String _settingsBoxName = 'soundwave_settings_box';

  late Box _playlistsBox;
  late Box _favoritesBox;
  late Box _settingsBox;

  static Future<StorageService> init() async {
    await Hive.initFlutter();
    final service = StorageService();
    service._playlistsBox = await Hive.openBox(_playlistsBoxName);
    service._favoritesBox = await Hive.openBox(_favoritesBoxName);
    service._settingsBox = await Hive.openBox(_settingsBoxName);
    return service;
  }

  // ==========================================
  // PLAYLISTS PERSISTENCE
  // ==========================================

  List<PlaylistModel> getPlaylists() {
    try {
      final jsonRaw = _playlistsBox.get('playlists_json_string');
      if (jsonRaw != null && jsonRaw is String && jsonRaw.isNotEmpty) {
        final List<dynamic> list = jsonDecode(jsonRaw);
        return list
            .map((item) =>
                PlaylistModel.fromJson(Map<String, dynamic>.from(item as Map)))
            .toList();
      }

      final raw = _playlistsBox.get('playlists_list');
      if (raw == null) return [];
      final List<dynamic> list = raw is String ? jsonDecode(raw) : raw;
      return list
          .map((item) =>
              PlaylistModel.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> savePlaylists(List<PlaylistModel> playlists) async {
    try {
      final data = playlists.map((p) => p.toJson()).toList();
      final jsonStr = jsonEncode(data);
      await _playlistsBox.put('playlists_json_string', jsonStr);
      await _playlistsBox.put('playlists_list', data);
      await _playlistsBox.flush();
    } catch (_) {}
  }

  Future<void> addOrUpdatePlaylist(PlaylistModel playlist) async {
    final list = getPlaylists();
    final index = list.indexWhere((p) => p.id == playlist.id);
    if (index >= 0) {
      list[index] = playlist;
    } else {
      list.insert(0, playlist);
    }
    await savePlaylists(list);
  }

  Future<void> deletePlaylist(String playlistId) async {
    final list = getPlaylists();
    list.removeWhere((p) => p.id == playlistId);
    await savePlaylists(list);
  }

  Future<void> addSongToPlaylist(String playlistId, SongModel song) async {
    final list = getPlaylists();
    final index = list.indexWhere((p) => p.id == playlistId);
    if (index >= 0) {
      final playlist = list[index];
      if (!playlist.songs.any((s) =>
          s.id == song.id || (s.path.isNotEmpty && s.path == song.path))) {
        final updatedSongs = List<SongModel>.from(playlist.songs)..add(song);
        list[index] = playlist.copyWith(songs: updatedSongs);
        await savePlaylists(list);
      }
    }
  }

  Future<void> removeSongFromPlaylist(String playlistId, String songId) async {
    final list = getPlaylists();
    final index = list.indexWhere((p) => p.id == playlistId);
    if (index >= 0) {
      final playlist = list[index];
      final updatedSongs = playlist.songs.where((s) => s.id != songId).toList();
      list[index] = playlist.copyWith(songs: updatedSongs);
      await savePlaylists(list);
    }
  }

  // ==========================================
  // FAVORITES PERSISTENCE
  // ==========================================

  Set<String> getFavoriteIds() {
    try {
      final list = _favoritesBox.get('favorite_ids');
      if (list == null) return {};
      return Set<String>.from(list as List);
    } catch (_) {
      return {};
    }
  }

  Set<String> getFavoritePaths() {
    try {
      final list = _favoritesBox.get('favorite_paths');
      if (list == null) return {};
      return Set<String>.from(list as List);
    } catch (_) {
      return {};
    }
  }

  List<SongModel> getFavoriteSongs() {
    try {
      final raw = _favoritesBox.get('favorite_songs_data');
      if (raw == null) return [];
      final List<dynamic> list = raw is String ? jsonDecode(raw) : raw;
      return list
          .map((item) => SongModel.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveFavorites({
    required Set<String> ids,
    required Set<String> paths,
    required List<SongModel> songs,
  }) async {
    try {
      await _favoritesBox.put('favorite_ids', ids.toList());
      await _favoritesBox.put('favorite_paths', paths.toList());
      final data = songs.map((s) => s.toJson()).toList();
      await _favoritesBox.put('favorite_songs_data', data);
      await _favoritesBox.flush();
    } catch (_) {}
  }

  // ==========================================
  // FILTER SETTINGS PERSISTENCE
  // ==========================================

  int getMinDurationSeconds() {
    return _settingsBox.get('min_duration_seconds', defaultValue: 0) as int;
  }

  Future<void> setMinDurationSeconds(int seconds) async {
    await _settingsBox.put('min_duration_seconds', seconds);
    await _settingsBox.flush();
  }

  List<String> getExcludedFolders() {
    try {
      final raw = _settingsBox.get('excluded_folders');
      if (raw == null) return [];
      return List<String>.from(raw as List);
    } catch (_) {
      return [];
    }
  }

  Future<void> setExcludedFolders(List<String> folders) async {
    await _settingsBox.put('excluded_folders', folders);
    await _settingsBox.flush();
  }

  Future<void> toggleExcludedFolder(String folder) async {
    final list = getExcludedFolders();
    if (list.contains(folder)) {
      list.remove(folder);
    } else {
      list.add(folder);
    }
    await setExcludedFolders(list);
  }
}
