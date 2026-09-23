import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:music_player/core/constants/app_images.dart';

import '../../../config/theme/app_colors.dart';
import '../../../config/theme/app_typography.dart';

class HomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  final bool isSearchActive;
  final bool isLoading;
  final VoidCallback onSearchToggle;
  final VoidCallback onRefreshLibrary;

  const HomeAppBar({
    super.key,
    required this.isSearchActive,
    required this.isLoading,
    required this.onSearchToggle,
    required this.onRefreshLibrary,
  });

  @override
  Size get preferredSize => Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textPrimary =
        theme.textTheme.bodyLarge?.color ?? AppColors.darkTextPrimary;

    return AppBar(
      title: Row(
        children: [
          Image.asset(AppImages.icon, width: 36.sp, height: 36.sp),
          Gap(10.w),
          Text('Music Player', style: AppTypography.titleLarge(textPrimary)),
        ],
      ),
      actions: [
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
