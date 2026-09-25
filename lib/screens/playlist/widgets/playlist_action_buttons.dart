import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import '../../../config/theme/app_colors.dart';
import '../../../config/theme/app_typography.dart';

class PlaylistActionButtons extends StatelessWidget {
  final VoidCallback onPlayAll;
  final VoidCallback onShuffle;
  final VoidCallback? onAddSongs;
  final VoidCallback? onDelete;

  const PlaylistActionButtons({
    super.key,
    required this.onPlayAll,
    required this.onShuffle,
    this.onAddSongs,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 8.h),
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              onPressed: onPlayAll,
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Play All'),
            ),
          ),
          Gap(10.w),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: onShuffle,
              style: OutlinedButton.styleFrom(
                padding: EdgeInsets.symmetric(vertical: 14.h),
                side: BorderSide(color: theme.dividerColor),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14.r),
                ),
              ),
              icon: Icon(
                Icons.shuffle_rounded,
                size: 20.sp,
                color: theme.colorScheme.onSurface,
              ),
              label: Text(
                'Shuffle',
                style: AppTypography.titleSmall(theme.colorScheme.onSurface),
              ),
            ),
          ),
          if (onAddSongs != null) ...[
            Gap(10.w),
            Container(
              decoration: BoxDecoration(
                border: Border.all(
                  color: theme.primaryColor.withValues(alpha: 0.4),
                ),
                borderRadius: BorderRadius.circular(14.r),
                color: theme.primaryColor.withValues(alpha: 0.1),
              ),
              child: IconButton(
                onPressed: onAddSongs,
                tooltip: 'Add Tracks to Playlist',
                icon: Icon(
                  Icons.playlist_add_rounded,
                  color: theme.primaryColor,
                  size: 24.sp,
                ),
              ),
            ),
          ],
          if (onDelete != null) ...[
            Gap(10.w),
            Container(
              decoration: BoxDecoration(
                border:
                    Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                borderRadius: BorderRadius.circular(14.r),
                color: AppColors.error.withValues(alpha: 0.08),
              ),
              child: IconButton(
                onPressed: onDelete,
                tooltip: 'Delete Playlist',
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.error,
                  size: 22.sp,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
