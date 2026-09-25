import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:gap/gap.dart';

import '../../config/theme/app_colors.dart';
import '../../config/theme/app_typography.dart';
import '../../data/models/song_model.dart';
import 'select_playlist_bottom_sheet.dart';
import 'song_artwork_widget.dart';
import 'song_details_bottom_sheet.dart';

class SongTile extends StatelessWidget {
  final SongModel song;
  final bool isPlaying;
  final VoidCallback? onTap;
  final VoidCallback? onFavoriteToggle;
  final VoidCallback? onRemove;

  const SongTile({
    super.key,
    required this.song,
    this.isPlaying = false,
    this.onTap,
    this.onFavoriteToggle,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textPrimary =
        theme.textTheme.bodyLarge?.color ?? AppColors.darkTextPrimary;
    final textSecondary =
        theme.textTheme.bodyMedium?.color ?? AppColors.darkTextSecondary;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 2.h),
      child: Slidable(
        key: ValueKey(song.id),
        endActionPane: ActionPane(
          motion: const DrawerMotion(),
          extentRatio: onRemove != null ? 0.22 : 0.44,
          children: [
            if (onRemove != null)
              CustomSlidableAction(
                onPressed: (_) => onRemove?.call(),
                backgroundColor: Colors.transparent,
                padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 6.h),
                child: Container(
                  width: 52.r,
                  height: 52.r,
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(14.r),
                    border: Border.all(
                      color: AppColors.error.withValues(alpha: 0.3),
                      width: 1,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.playlist_remove_rounded,
                        color: AppColors.error,
                        size: 20.sp,
                      ),
                      Gap(2.h),
                      Text(
                        'Remove',
                        style: AppTypography.labelSmall(AppColors.error)
                            .copyWith(
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              CustomSlidableAction(
                onPressed: (context) {
                  SelectPlaylistBottomSheet.show(context, song: song);
                },
                backgroundColor: Colors.transparent,
                padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 6.h),
                child: Container(
                  width: 52.r,
                  height: 52.r,
                  decoration: BoxDecoration(
                    color: theme.primaryColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(14.r),
                    border: Border.all(
                      color: theme.primaryColor.withValues(alpha: 0.3),
                      width: 1,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.playlist_add_rounded,
                        color: theme.primaryColor,
                        size: 20.sp,
                      ),
                      Gap(2.h),
                      Text(
                        'Playlist',
                        style: AppTypography.labelSmall(
                          theme.primaryColor,
                        ).copyWith(
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              CustomSlidableAction(
                onPressed: (context) {
                  SongDetailsBottomSheet.show(context, song: song);
                },
                backgroundColor: Colors.transparent,
                padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 6.h),
                child: Container(
                  width: 52.r,
                  height: 52.r,
                  decoration: BoxDecoration(
                    color: theme.dividerColor.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(14.r),
                    border: Border.all(
                      color: theme.dividerColor,
                      width: 1,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        color: textSecondary,
                        size: 20.sp,
                      ),
                      Gap(2.h),
                      Text(
                        'Details',
                        style: AppTypography.labelSmall(textSecondary).copyWith(
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Container(
              padding: EdgeInsets.fromLTRB(14.w, 10.h, 10.w, 10.h),
              decoration: BoxDecoration(
                color: isPlaying
                    ? theme.primaryColor.withValues(alpha: 0.1)
                    : Colors.transparent,
                border: isPlaying
                    ? Border.all(
                        color: theme.primaryColor.withValues(alpha: 0.3),
                        width: 1,
                      )
                    : null,
              ),
              child: Row(
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      SongArtworkWidget(
                        song: song,
                        size: 48.r,
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      if (isPlaying)
                        Container(
                          width: 48.r,
                          height: 48.r,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                          child: Center(
                            child: Icon(
                              Icons.equalizer_rounded,
                              color: Colors.white,
                              size: 24.sp,
                            ),
                          ),
                        ),
                    ],
                  ),
                  Gap(14.w),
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
                          '${song.duration}  |  ${song.artist}  |  ${song.album}',
                          style: AppTypography.bodySmall(textSecondary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Gap(6.w),
                  IconButton(
                    onPressed: onFavoriteToggle,
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      song.isFavorite
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: song.isFavorite ? AppColors.error : textSecondary,
                      size: 20.sp,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
