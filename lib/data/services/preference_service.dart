import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/app_keys.dart';
import '../models/song_model.dart';

class PreferenceService {
  final SharedPreferences _prefs;

  PreferenceService(this._prefs);

  ThemeMode getThemeMode() {
    final modeString = _prefs.getString(AppKeys.themeMode);
    switch (modeString) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    String value;
    switch (mode) {
      case ThemeMode.light:
        value = 'light';
        break;
      case ThemeMode.dark:
        value = 'dark';
        break;
      case ThemeMode.system:
        value = 'system';
        break;
    }
    await _prefs.setString(AppKeys.themeMode, value);
  }

  Color getPrimaryColor() {
    final colorValue = _prefs.getInt(AppKeys.primaryColor);
    if (colorValue != null) {
      return Color(colorValue);
    }
    // Default primary accent: Deep Violet / Indigo
    return const Color(0xFF6366F1);
  }

  Future<void> savePrimaryColor(Color color) async {
    await _prefs.setInt(AppKeys.primaryColor, color.toARGB32());
  }

  bool isFirstTime() {
    return _prefs.getBool(AppKeys.isFirstTime) ?? true;
  }

  Future<void> setFirstTime(bool value) async {
    await _prefs.setBool(AppKeys.isFirstTime, value);
  }

  // -------------------------------------------------------------
  // User Saved Songs Persistence
  // -------------------------------------------------------------

  Set<String> getSavedSongIds() {
    final list = _prefs.getStringList(AppKeys.savedSongIds) ?? [];
    return list.toSet();
  }

  Set<String> getSavedSongPaths() {
    final list = _prefs.getStringList(AppKeys.savedSongPaths) ?? [];
    return list.toSet();
  }

  Future<void> saveSavedSongIdsAndPaths({
    required Set<String> ids,
    required Set<String> paths,
  }) async {
    await _prefs.setStringList(AppKeys.savedSongIds, ids.toList());
    await _prefs.setStringList(AppKeys.savedSongPaths, paths.toList());
  }

  List<SongModel> getSavedSongsCache() {
    final jsonStr = _prefs.getString(AppKeys.savedSongsJson);
    if (jsonStr == null || jsonStr.isEmpty) return [];
    try {
      final list = jsonDecode(jsonStr) as List<dynamic>;
      return list
          .map((item) => SongModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveSavedSongsCache(List<SongModel> songs) async {
    try {
      final list = songs.map((s) => s.toJson()).toList();
      await _prefs.setString(AppKeys.savedSongsJson, jsonEncode(list));
    } catch (_) {}
  }

  // -------------------------------------------------------------
  // Filter Settings Persistence
  // -------------------------------------------------------------

  int getMinDurationSeconds() {
    return _prefs.getInt('settings_min_duration_seconds') ?? 0;
  }

  Future<void> saveMinDurationSeconds(int seconds) async {
    await _prefs.setInt('settings_min_duration_seconds', seconds);
  }

  List<String> getExcludedFolders() {
    return _prefs.getStringList('settings_excluded_folders') ?? [];
  }

  Future<void> saveExcludedFolders(List<String> folders) async {
    await _prefs.setStringList('settings_excluded_folders', folders);
  }

  // -------------------------------------------------------------
  // Last Played Song Persistence
  // -------------------------------------------------------------

  SongModel? getLastPlayedSong() {
    final jsonStr = _prefs.getString('last_played_song_json');
    if (jsonStr == null || jsonStr.isEmpty) return null;
    try {
      final map = jsonDecode(jsonStr) as Map<String, dynamic>;
      return SongModel.fromJson(map);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveLastPlayedSong(SongModel song) async {
    try {
      final jsonStr = jsonEncode(song.toJson());
      await _prefs.setString('last_played_song_json', jsonStr);
    } catch (_) {}
  }

  // -------------------------------------------------------------
  // Playlists Persistence (Redundant SharedPreferences Backup)
  // -------------------------------------------------------------

  String? getPlaylistsJson() {
    return _prefs.getString('playlists_json_string');
  }

  Future<void> savePlaylistsJson(String jsonString) async {
    await _prefs.setString('playlists_json_string', jsonString);
  }
}
