import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import '../../config/theme/app_colors.dart';
import '../../config/theme/app_typography.dart';
import '../../data/models/song_model.dart';
import 'rename_song_dialog.dart';
import 'song_details_bottom_sheet.dart';

class SongTile extends StatelessWidget {
  final SongModel song;
  final bool isPlaying;
  final VoidCallback? onTap;
  final VoidCallback? onFavoriteToggle;
  final Function(String newName)? onRename;
  final VoidCallback? onDelete;

  const SongTile({
    super.key,
    required this.song,
    this.isPlaying = false,
    this.onTap,
    this.onFavoriteToggle,
    this.onRename,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textPrimary =
        theme.textTheme.bodyLarge?.color ?? AppColors.darkTextPrimary;
    final textSecondary =
        theme.textTheme.bodyMedium?.color ?? AppColors.darkTextSecondary;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16.r),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
          margin: EdgeInsets.symmetric(vertical: 4.h),
          decoration: BoxDecoration(
            color: isPlaying
                ? theme.primaryColor.withValues(alpha: 0.1)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(16.r),
            border: isPlaying
                ? Border.all(
                    color: theme.primaryColor.withValues(alpha: 0.3),
                    width: 1,
                  )
                : null,
          ),
          child: Row(
            children: [
              // Artwork / Gradient Icon
              Container(
                width: 48.r,
                height: 48.r,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: song.gradientColors,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12.r),
                  boxShadow: [
                    BoxShadow(
                      color: song.gradientColors.first.withValues(alpha: 0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Center(
                  child: Icon(
                    isPlaying ? Icons.equalizer_rounded : Icons.music_note_rounded,
                    color: Colors.white,
                    size: 24.sp,
                  ),
                ),
              ),
              Gap(14.w),
              // Song Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      song.title,
                      style: isPlaying
                          ? AppTypography.titleSmall(theme.primaryColor)
                          : AppTypography.titleSmall(textPrimary),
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
              Gap(8.w),
              // Duration
              Text(
                song.duration,
                style: AppTypography.labelSmall(textSecondary),
              ),
              Gap(6.w),
              // Favorite Toggle
              IconButton(
                icon: Icon(
                  song.isFavorite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: song.isFavorite ? AppColors.error : textSecondary,
                  size: 20.sp,
                ),
                onPressed: onFavoriteToggle,
                constraints: const BoxConstraints(),
                padding: EdgeInsets.all(6.r),
              ),
              // More Options Menu
              PopupMenuButton<String>(
                icon: Icon(
                  Icons.more_vert_rounded,
                  color: textSecondary,
                  size: 20.sp,
                ),
                color: theme.cardColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14.r),
                ),
                onSelected: (value) {
                  if (value == 'info') {
                    SongDetailsBottomSheet.show(
                      context,
                      song: song,
                      onRename: onRename,
                      onDelete: onDelete,
                    );
                  } else if (value == 'rename') {
                    if (onRename != null) {
                      RenameSongDialog.show(
                        context,
                        song: song,
                        onConfirm: onRename!,
                      );
                    }
                  } else if (value == 'delete') {
                    onDelete?.call();
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'info',
                    child: Row(
                      children: [
                        Icon(Icons.info_outline_rounded,
                            size: 18.sp, color: textPrimary),
                        Gap(10.w),
                        Text('Song Details',
                            style: AppTypography.bodyMedium(textPrimary)),
                      ],
                    ),
                  ),
                  if (onRename != null)
                    PopupMenuItem(
                      value: 'rename',
                      child: Row(
                        children: [
                          Icon(Icons.drive_file_rename_outline_rounded,
                              size: 18.sp, color: textPrimary),
                          Gap(10.w),
                          Text('Rename File',
                              style: AppTypography.bodyMedium(textPrimary)),
                        ],
                      ),
                    ),
                  if (onDelete != null)
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline_rounded,
                              size: 18.sp, color: AppColors.error),
                          Gap(10.w),
                          Text('Remove from Device',
                              style: AppTypography.bodyMedium(AppColors.error)),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
