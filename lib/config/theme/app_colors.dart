import 'package:flutter/material.dart';

abstract final class AppColors {
  // Available Primary Accent Swatches
  static const List<Color> primaryOptions = [
    Color(0xFF6366F1), // Electric Indigo / Violet (Default)
    Color(0xFF06B6D4), // Neon Cyan
    Color(0xFF10B981), // Emerald Green
    Color(0xFFF59E0B), // Golden Amber
    Color(0xFFEC4899), // Hot Pink
    Color(0xFF8B5CF6), // Royal Purple
    Color(0xFFEF4444), // Crimson Flame
    Color(0xFF3B82F6), // Deep Sky Blue
  ];

  static const List<String> primaryOptionNames = [
    'Indigo Violet',
    'Neon Cyan',
    'Emerald',
    'Golden Amber',
    'Hot Pink',
    'Royal Purple',
    'Crimson Flame',
    'Sky Blue',
  ];

  // Dark Theme Palette
  static const Color darkBackground = Color(0xFF0D0E15);
  static const Color darkSurface = Color(0xFF161822);
  static const Color darkCard = Color(0xFF1F2232);
  static const Color darkCardElevated = Color(0xFF282C3F);
  static const Color darkBorder = Color(0xFF2E3349);
  static const Color darkTextPrimary = Color(0xFFF8FAFC);
  static const Color darkTextSecondary = Color(0xFF94A3B8);
  static const Color darkTextMuted = Color(0xFF64748B);

  // Light Theme Palette
  static const Color lightBackground = Color(0xFFF8FAFC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFF1F5F9);
  static const Color lightCardElevated = Color(0xFFE2E8F0);
  static const Color lightBorder = Color(0xFFE2E8F0);
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF475569);
  static const Color lightTextMuted = Color(0xFF94A3B8);

  // Shimmer Colors
  static const Color darkShimmerBase = Color(0xFF1F2232);
  static const Color darkShimmerHighlight = Color(0xFF2D3247);

  static const Color lightShimmerBase = Color(0xFFE2E8F0);
  static const Color lightShimmerHighlight = Color(0xFFF8FAFC);

  // Functional Colors
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
}
