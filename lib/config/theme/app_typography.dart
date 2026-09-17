import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';

abstract final class AppTypography {
  // Display & Headline styles
  static TextStyle displayLarge(Color color) => GoogleFonts.outfit(
        fontSize: 32.sp,
        fontWeight: FontWeight.w700,
        color: color,
        letterSpacing: -0.5,
      );

  static TextStyle displayMedium(Color color) => GoogleFonts.outfit(
        fontSize: 26.sp,
        fontWeight: FontWeight.w700,
        color: color,
        letterSpacing: -0.3,
      );

  static TextStyle displaySmall(Color color) => GoogleFonts.outfit(
        fontSize: 22.sp,
        fontWeight: FontWeight.w600,
        color: color,
      );

  // Title styles
  static TextStyle titleLarge(Color color) => GoogleFonts.outfit(
        fontSize: 18.sp,
        fontWeight: FontWeight.w600,
        color: color,
      );

  static TextStyle titleMedium(Color color) => GoogleFonts.outfit(
        fontSize: 16.sp,
        fontWeight: FontWeight.w600,
        color: color,
      );

  static TextStyle titleSmall(Color color) => GoogleFonts.outfit(
        fontSize: 14.sp,
        fontWeight: FontWeight.w600,
        color: color,
      );

  // Body styles
  static TextStyle bodyLarge(Color color) => GoogleFonts.outfit(
        fontSize: 15.sp,
        fontWeight: FontWeight.w400,
        color: color,
      );

  static TextStyle bodyMedium(Color color) => GoogleFonts.outfit(
        fontSize: 13.sp,
        fontWeight: FontWeight.w400,
        color: color,
      );

  static TextStyle bodySmall(Color color) => GoogleFonts.outfit(
        fontSize: 12.sp,
        fontWeight: FontWeight.w400,
        color: color,
      );

  // Label styles
  static TextStyle labelLarge(Color color) => GoogleFonts.outfit(
        fontSize: 13.sp,
        fontWeight: FontWeight.w600,
        color: color,
      );

  static TextStyle labelMedium(Color color) => GoogleFonts.outfit(
        fontSize: 11.sp,
        fontWeight: FontWeight.w500,
        color: color,
      );

  static TextStyle labelSmall(Color color) => GoogleFonts.outfit(
        fontSize: 10.sp,
        fontWeight: FontWeight.w500,
        color: color,
      );

  /// Generates a complete TextTheme configured for light/dark mode
  static TextTheme createTextTheme(Color primaryTextColor, Color secondaryTextColor) {
    return TextTheme(
      displayLarge: displayLarge(primaryTextColor),
      displayMedium: displayMedium(primaryTextColor),
      displaySmall: displaySmall(primaryTextColor),
      headlineLarge: displayMedium(primaryTextColor),
      headlineMedium: displaySmall(primaryTextColor),
      headlineSmall: titleLarge(primaryTextColor),
      titleLarge: titleLarge(primaryTextColor),
      titleMedium: titleMedium(primaryTextColor),
      titleSmall: titleSmall(primaryTextColor),
      bodyLarge: bodyLarge(primaryTextColor),
      bodyMedium: bodyMedium(secondaryTextColor),
      bodySmall: bodySmall(secondaryTextColor),
      labelLarge: labelLarge(primaryTextColor),
      labelMedium: labelMedium(secondaryTextColor),
      labelSmall: labelSmall(secondaryTextColor),
    );
  }
}
