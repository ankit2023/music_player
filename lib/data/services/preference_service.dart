import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/app_keys.dart';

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
}
