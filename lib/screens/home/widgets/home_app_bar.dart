import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import '../../../config/theme/app_colors.dart';
import '../../../config/theme/app_typography.dart';

class HomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  final bool isSearchActive;
  final bool isLoading;
  final VoidCallback onSearchToggle;
  final VoidCallback onToggleLoading;

  const HomeAppBar({
    super.key,
    required this.isSearchActive,
    required this.isLoading,
    required this.onSearchToggle,
    required this.onToggleLoading,
  });

  @override
  Size get preferredSize => Size.fromHeight(60.h);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textPrimary =
        theme.textTheme.bodyLarge?.color ?? AppColors.darkTextPrimary;

    return AppBar(
      title: Row(
        children: [
          Container(
            padding: EdgeInsets.all(8.r),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  theme.primaryColor,
                  theme.primaryColor.withValues(alpha: 0.7),
                ],
              ),
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Icon(
              Icons.graphic_eq_rounded,
              color: Colors.white,
              size: 20.sp,
            ),
          ),
          Gap(10.w),
          Text(
            'SoundWave',
            style: AppTypography.titleLarge(textPrimary),
          ),
        ],
      ),
      actions: [
        // Shimmer loading toggle demo button
        IconButton(
          icon: Icon(
            isLoading ? Icons.hourglass_top_rounded : Icons.auto_awesome_rounded,
            color: isLoading ? theme.primaryColor : textPrimary,
            size: 22.sp,
          ),
          tooltip: 'Toggle Shimmer Preview',
          onPressed: onToggleLoading,
        ),
        IconButton(
          icon: Icon(
            isSearchActive ? Icons.close_rounded : Icons.search_rounded,
            color: isSearchActive ? theme.primaryColor : textPrimary,
            size: 24.sp,
          ),
          tooltip: 'Search Songs',
          onPressed: onSearchToggle,
        ),
        Gap(6.w),
      ],
    );
  }
}
