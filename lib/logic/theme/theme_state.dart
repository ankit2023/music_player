import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

class ThemeState extends Equatable {
  final ThemeMode themeMode;
  final Color primaryColor;
  final bool isLoading;
  final String? errorMessage;

  const ThemeState({
    this.themeMode = ThemeMode.dark,
    this.primaryColor = const Color(0xFF6366F1),
    this.isLoading = false,
    this.errorMessage,
  });

  ThemeState copyWith({
    ThemeMode? themeMode,
    Color? primaryColor,
    bool? isLoading,
    String? errorMessage,
  }) {
    return ThemeState(
      themeMode: themeMode ?? this.themeMode,
      primaryColor: primaryColor ?? this.primaryColor,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [themeMode, primaryColor, isLoading, errorMessage];
}
