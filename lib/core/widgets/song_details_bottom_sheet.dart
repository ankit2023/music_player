import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';

import '../../config/routes/app_router.dart';
import '../../config/theme/app_colors.dart';
import '../../config/theme/app_typography.dart';
import '../../data/models/song_model.dart';
import 'select_playlist_bottom_sheet.dart';
import 'song_artwork_widget.dart';

class SongDetailsBottomSheet extends StatelessWidget {
  final SongModel song;

  const SongDetailsBottomSheet({
    super.key,
    required this.song,
  });

  static Future<void> show(
    BuildContext context, {
    required SongModel song,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (_) => SongDetailsBottomSheet(
        song: song,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textPrimary =
        theme.textTheme.bodyLarge?.color ?? AppColors.darkTextPrimary;
    final textSecondary =
        theme.textTheme.bodyMedium?.color ?? AppColors.darkTextSecondary;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: theme.dividerColor,
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),
            ),
            Gap(20.h),
            Row(
              children: [
                SongArtworkWidget(
                  song: song,
                  size: 52.r,
                  borderRadius: BorderRadius.circular(14.r),
                ),
                Gap(16.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        song.title,
                        style: AppTypography.titleMedium(textPrimary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Gap(4.h),
                      Text(
                        '${song.artist} • ${song.album}',
                        style: AppTypography.bodySmall(textSecondary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Gap(12.h),
            _MetadataRow(
              label: 'Duration',
              value: song.duration,
              icon: Icons.timer_outlined,
            ),
            _MetadataRow(
              label: 'Audio Format',
              value: song.format,
              icon: Icons.audio_file_outlined,
            ),
            _MetadataRow(
              label: 'Bitrate',
              value: song.bitrate,
              icon: Icons.speed_rounded,
            ),
            _MetadataRow(
              label: 'File Size',
              value: song.size,
              icon: Icons.folder_open_rounded,
            ),
            _MetadataRow(
              label: 'Actual Path',
              value: song.path.isNotEmpty ? song.path : 'N/A',
              icon: Icons.storage_rounded,
              isPath: true,
            ),
            if (song.contentUri != null)
              _MetadataRow(
                label: 'Content URI',
                value: song.contentUri!,
                icon: Icons.link_rounded,
                isPath: true,
              ),
            Gap(16.h),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  final navContext =
                      AppRouter.router.routerDelegate.navigatorKey.currentContext;
                  Navigator.of(context).pop();
                  if (navContext != null) {
                    SelectPlaylistBottomSheet.show(navContext, song: song);
                  }
                },
                style: OutlinedButton.styleFrom(
                  padding: EdgeInsets.symmetric(vertical: 12.h),
                  side: BorderSide(
                    color: theme.primaryColor.withValues(alpha: 0.5),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                ),
                icon: Icon(
                  Icons.playlist_add_rounded,
                  color: theme.primaryColor,
                  size: 22.sp,
                ),
                label: Text(
                  'Add to Playlist',
                  style: AppTypography.titleSmall(theme.primaryColor),
                ),
              ),
            ),
            Gap(12.h),
          ],
        ),
      ),
    );
  }
}

class _MetadataRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final bool isPath;

  const _MetadataRow({
    required this.label,
    required this.value,
    required this.icon,
    this.isPath = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textPrimary =
        theme.textTheme.bodyLarge?.color ?? AppColors.darkTextPrimary;
    final textSecondary =
        theme.textTheme.bodyMedium?.color ?? AppColors.darkTextSecondary;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 6.h),
      child: Row(
        crossAxisAlignment: isPath
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          Icon(icon, size: 18.sp, color: theme.primaryColor),
          Gap(12.w),
          Text(label, style: AppTypography.bodySmall(textSecondary)),
          const Spacer(),
          Expanded(
            flex: isPath ? 2 : 1,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AppTypography.labelMedium(textPrimary),
              maxLines: isPath ? 3 : 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
