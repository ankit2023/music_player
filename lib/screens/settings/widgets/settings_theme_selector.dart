import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import '../../../config/theme/app_colors.dart';
import '../../../config/theme/app_typography.dart';
import '../../../core/utils/di_injector.dart';
import '../../../logic/theme/theme_cubit.dart';

class SettingsThemeSelector extends StatelessWidget {
  final ThemeMode currentMode;

  const SettingsThemeSelector({
    super.key,
    required this.currentMode,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16.w),
      padding: EdgeInsets.all(6.r),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: theme.dividerColor, width: 0.8),
      ),
      child: Row(
        children: [
          Expanded(
            child: _ThemeOptionItem(
              icon: Icons.brightness_auto_rounded,
              label: 'System',
              isSelected: currentMode == ThemeMode.system,
              onTap: () => sl<ThemeCubit>().changeThemeMode(ThemeMode.system),
            ),
          ),
          Gap(6.w),
          Expanded(
            child: _ThemeOptionItem(
              icon: Icons.light_mode_rounded,
              label: 'Light',
              isSelected: currentMode == ThemeMode.light,
              onTap: () => sl<ThemeCubit>().changeThemeMode(ThemeMode.light),
            ),
          ),
          Gap(6.w),
          Expanded(
            child: _ThemeOptionItem(
              icon: Icons.dark_mode_rounded,
              label: 'Dark',
              isSelected: currentMode == ThemeMode.dark,
              onTap: () => sl<ThemeCubit>().changeThemeMode(ThemeMode.dark),
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeOptionItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _ThemeOptionItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textPrimary =
        theme.textTheme.bodyLarge?.color ?? AppColors.darkTextPrimary;
    final textSecondary =
        theme.textTheme.bodyMedium?.color ?? AppColors.darkTextSecondary;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(vertical: 12.h),
        decoration: BoxDecoration(
          color: isSelected ? theme.primaryColor : Colors.transparent,
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: isSelected ? Colors.white : textSecondary,
              size: 22.sp,
            ),
            Gap(4.h),
            Text(
              label,
              style: isSelected
                  ? AppTypography.labelMedium(Colors.white)
                  : AppTypography.labelMedium(textPrimary),
            ),
          ],
        ),
      ),
    );
  }
}
