import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/services/preference_service.dart';
import 'theme_state.dart';

class ThemeCubit extends Cubit<ThemeState> {
  final PreferenceService _preferenceService;

  ThemeCubit(this._preferenceService)
    : super(
        ThemeState(
          themeMode: _preferenceService.getThemeMode(),
          primaryColor: _preferenceService.getPrimaryColor(),
        ),
      );

  Future<void> changeThemeMode(ThemeMode mode) async {
    emit(state.copyWith(themeMode: mode));
    await _preferenceService.saveThemeMode(mode);
  }

  Future<void> changePrimaryColor(Color color) async {
    emit(state.copyWith(primaryColor: color));
    await _preferenceService.savePrimaryColor(color);
  }
}
