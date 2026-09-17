import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import '../../../config/theme/app_colors.dart';
import '../../../config/theme/app_typography.dart';

class AppBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const AppBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textSecondary =
        theme.textTheme.bodyMedium?.color ?? AppColors.darkTextSecondary;

    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        border: Border(
          top: BorderSide(color: theme.dividerColor, width: 0.8),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 6.h),
          child: Row(
            children: [
              Expanded(
                child: _NavBarItem(
                  key: const ValueKey('nav_songs'),
                  icon: Icons.music_note_rounded,
                  activeIcon: Icons.music_note_rounded,
                  label: 'Songs',
                  isSelected: currentIndex == 0,
                  onTap: () => onTap(0),
                  primaryColor: theme.primaryColor,
                  textSecondary: textSecondary,
                ),
              ),
              Expanded(
                child: _NavBarItem(
                  key: const ValueKey('nav_saved'),
                  icon: Icons.favorite_border_rounded,
                  activeIcon: Icons.favorite_rounded,
                  label: 'Saved',
                  isSelected: currentIndex == 1,
                  onTap: () => onTap(1),
                  primaryColor: theme.primaryColor,
                  textSecondary: textSecondary,
                ),
              ),
              Expanded(
                child: _NavBarItem(
                  key: const ValueKey('nav_playlists'),
                  icon: Icons.queue_music_rounded,
                  activeIcon: Icons.queue_music_rounded,
                  label: 'Playlists',
                  isSelected: currentIndex == 2,
                  onTap: () => onTap(2),
                  primaryColor: theme.primaryColor,
                  textSecondary: textSecondary,
                ),
              ),
              Expanded(
                child: _NavBarItem(
                  key: const ValueKey('nav_settings'),
                  icon: Icons.settings_outlined,
                  activeIcon: Icons.settings_rounded,
                  label: 'Settings',
                  isSelected: currentIndex == 3,
                  onTap: () => onTap(3),
                  primaryColor: theme.primaryColor,
                  textSecondary: textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavBarItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final Color primaryColor;
  final Color textSecondary;

  const _NavBarItem({
    super.key,
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isSelected,
    required this.onTap,
    required this.primaryColor,
    required this.textSecondary,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 4.h),
            decoration: BoxDecoration(
              color: isSelected
                  ? primaryColor.withValues(alpha: 0.15)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Icon(
              isSelected ? activeIcon : icon,
              color: isSelected ? primaryColor : textSecondary,
              size: 22.sp,
            ),
          ),
          Gap(2.h),
          Text(
            label,
            style: isSelected
                ? AppTypography.labelSmall(primaryColor)
                : AppTypography.labelSmall(textSecondary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
