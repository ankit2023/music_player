import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import '../../../config/theme/app_colors.dart';
import '../../../config/theme/app_typography.dart';
import '../../../data/models/playlist_model.dart';

class PlaylistHeaderBanner extends StatelessWidget {
  final PlaylistModel playlist;

  const PlaylistHeaderBanner({
    super.key,
    required this.playlist,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textPrimary =
        theme.textTheme.bodyLarge?.color ?? AppColors.darkTextPrimary;
    final textSecondary =
        theme.textTheme.bodyMedium?.color ?? AppColors.darkTextSecondary;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
      child: Row(
        children: [
          Container(
            width: 100.r,
            height: 100.r,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: playlist.gradientColors,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20.r),
              boxShadow: [
                BoxShadow(
                  color: playlist.gradientColors.first.withValues(alpha: 0.35),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Center(
              child: Icon(
                playlist.icon,
                color: Colors.white,
                size: 48.sp,
              ),
            ),
          ),
          Gap(18.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  playlist.name,
                  style: AppTypography.titleLarge(textPrimary),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                Gap(6.h),
                Text(
                  playlist.description,
                  style: AppTypography.bodySmall(textSecondary),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                Gap(8.h),
                Text(
                  '${playlist.songCount} songs • Updated today',
                  style: AppTypography.labelSmall(theme.primaryColor),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
