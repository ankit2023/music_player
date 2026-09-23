import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';

import '../../config/theme/app_colors.dart';
import '../../config/theme/app_typography.dart';
import '../../data/models/song_model.dart';
import 'rename_song_dialog.dart';

class SongDetailsBottomSheet extends StatelessWidget {
  final SongModel song;
  final Function(String newName)? onRename;
  final VoidCallback? onDelete;

  const SongDetailsBottomSheet({
    super.key,
    required this.song,
    this.onRename,
    this.onDelete,
  });

  static Future<void> show(
    BuildContext context, {
    required SongModel song,
    Function(String newName)? onRename,
    VoidCallback? onDelete,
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
        onRename: onRename,
        onDelete: onDelete,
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
                Container(
                  width: 52.r,
                  height: 52.r,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: song.gradientColors,
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  child: const Icon(
                    Icons.music_note_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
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
            Row(
              children: [
                if (onRename != null)
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(
                        Icons.drive_file_rename_outline_rounded,
                        size: 18,
                      ),
                      label: const Text('Rename'),
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.symmetric(vertical: 12.h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                      ),
                      onPressed: () {
                        Navigator.of(context).pop();
                        RenameSongDialog.show(
                          context,
                          song: song,
                          onConfirm: onRename!,
                        );
                      },
                    ),
                  ),
                if (onRename != null && onDelete != null) Gap(12.w),
                if (onDelete != null)
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        size: 18,
                        color: AppColors.error,
                      ),
                      label: Text(
                        'Delete',
                        style: TextStyle(color: AppColors.error),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: const BorderSide(color: AppColors.error),
                        padding: EdgeInsets.symmetric(vertical: 12.h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                      ),
                      onPressed: () {
                        Navigator.of(context).pop();
                        onDelete!();
                      },
                    ),
                  ),
              ],
            ),
            Gap(8.h),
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
