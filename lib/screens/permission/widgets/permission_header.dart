import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import '../../../config/theme/app_colors.dart';
import '../../../config/theme/app_typography.dart';

class PermissionHeader extends StatelessWidget {
  const PermissionHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textPrimary =
        theme.textTheme.bodyLarge?.color ?? AppColors.darkTextPrimary;
    final textSecondary =
        theme.textTheme.bodyMedium?.color ?? AppColors.darkTextSecondary;

    return Column(
      children: [
        Container(
          width: 90.r,
          height: 90.r,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                theme.primaryColor,
                theme.primaryColor.withValues(alpha: 0.6),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: theme.primaryColor.withValues(alpha: 0.35),
                blurRadius: 24,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Icon(
            Icons.security_rounded,
            color: Colors.white,
            size: 46.sp,
          ),
        ),
        Gap(20.h),
        Text(
          'Required Permissions',
          style: AppTypography.displaySmall(textPrimary),
          textAlign: TextAlign.center,
        ),
        Gap(8.h),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.w),
          child: Text(
            'To discover your music library and deliver background audio playback, SoundWave requires access to your device media.',
            style: AppTypography.bodyMedium(textSecondary),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}
