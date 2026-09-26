import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';

import '../../config/theme/app_colors.dart';
import '../../config/theme/app_typography.dart';
import '../../data/models/song_model.dart';
import '../../logic/playlist/playlist_cubit.dart';
import '../../logic/playlist/playlist_state.dart';
import '../utils/di_injector.dart';
import 'playlist_create_bottom_sheet.dart';
import 'song_artwork_widget.dart';

class SelectPlaylistBottomSheet extends StatelessWidget {
  final SongModel song;

  const SelectPlaylistBottomSheet({super.key, required this.song});

  static Future<void> show(BuildContext context, {required SongModel song}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (_) => SelectPlaylistBottomSheet(song: song),
    );
  }

  void _showNewPlaylistSheet(BuildContext context) {
    PlaylistCreateBottomSheet.show(
      context,
      onCreate: (name, colors) async {
        final cubit = sl<PlaylistCubit>();
        await cubit.createPlaylist(name, colors, initialSongs: [song]);
        if (context.mounted) {
          final messenger = ScaffoldMessenger.of(context);
          Navigator.of(context).pop();
          messenger.showSnackBar(
            SnackBar(
              content: Text('Created "$name" and added track!'),
              behavior: SnackBarBehavior.floating,
              backgroundColor: AppColors.success,
            ),
          );
        }
      },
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
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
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
            Gap(16.h),
            Text(
              'Add to Playlist',
              style: AppTypography.titleLarge(textPrimary),
            ),
            Gap(10.h),
            // Song preview snippet
            Container(
              padding: EdgeInsets.all(10.r),
              decoration: BoxDecoration(
                color: theme.primaryColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(
                  color: theme.primaryColor.withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                children: [
                  SongArtworkWidget(
                    song: song,
                    size: 42.r,
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  Gap(12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          song.title,
                          style: AppTypography.titleSmall(textPrimary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Gap(2.h),
                        Text(
                          '${song.artist} • ${song.duration}',
                          style: AppTypography.bodySmall(textSecondary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Gap(16.h),
            // Create New Playlist option
            InkWell(
              onTap: () {
                _showNewPlaylistSheet(context);
              },
              borderRadius: BorderRadius.circular(14.r),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: theme.primaryColor.withValues(alpha: 0.4),
                  ),
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40.r,
                      height: 40.r,
                      decoration: BoxDecoration(
                        color: theme.primaryColor.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.add_rounded,
                        color: theme.primaryColor,
                        size: 24.sp,
                      ),
                    ),
                    Gap(14.w),
                    Expanded(
                      child: Text(
                        'Create New Playlist',
                        style: AppTypography.titleMedium(theme.primaryColor),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Gap(12.h),
            Text(
              'Your Playlists',
              style: AppTypography.labelMedium(textSecondary),
            ),
            Gap(8.h),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: 280.h),
              child: BlocBuilder<PlaylistCubit, PlaylistState>(
                builder: (context, state) {
                  final playlists = state.playlists;
                  if (playlists.isEmpty) {
                    return Padding(
                      padding: EdgeInsets.symmetric(vertical: 24.h),
                      child: Center(
                        child: Text(
                          'No playlists yet. Tap "Create New Playlist" above!',
                          style: AppTypography.bodySmall(textSecondary),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    shrinkWrap: true,
                    itemCount: playlists.length,
                    separatorBuilder: (_, _) => Gap(8.h),
                    itemBuilder: (context, index) {
                      final playlist = playlists[index];
                      final alreadyAdded = playlist.songs.any(
                        (s) =>
                            s.id == song.id ||
                            (s.path.isNotEmpty && s.path == song.path),
                      );

                      return InkWell(
                        onTap: alreadyAdded
                            ? null
                            : () async {
                                final messenger = ScaffoldMessenger.of(context);
                                final cubit = sl<PlaylistCubit>();
                                await cubit.addSongToPlaylist(
                                  playlist.id,
                                  song,
                                );
                                if (context.mounted) {
                                  Navigator.of(context).pop();
                                  messenger.showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Added "${song.title}" to ${playlist.name}',
                                      ),
                                      behavior: SnackBarBehavior.floating,
                                      backgroundColor: AppColors.success,
                                    ),
                                  );
                                }
                              },
                        borderRadius: BorderRadius.circular(14.r),
                        child: Container(
                          padding: EdgeInsets.all(10.r),
                          decoration: BoxDecoration(
                            color: theme.cardColor,
                            borderRadius: BorderRadius.circular(14.r),
                            border: Border.all(color: theme.dividerColor),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 44.r,
                                height: 44.r,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: playlist.gradientColors,
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  borderRadius: BorderRadius.circular(10.r),
                                ),
                                child: Icon(
                                  playlist.icon,
                                  color: Colors.white,
                                  size: 22.sp,
                                ),
                              ),
                              Gap(12.w),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      playlist.name,
                                      style: AppTypography.titleSmall(
                                        textPrimary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Gap(2.h),
                                    Text(
                                      '${playlist.songCount} tracks',
                                      style: AppTypography.bodySmall(
                                        textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (alreadyAdded)
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 8.w,
                                    vertical: 4.h,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.dividerColor.withValues(
                                      alpha: 0.5,
                                    ),
                                    borderRadius: BorderRadius.circular(6.r),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.check_rounded,
                                        size: 14.sp,
                                        color: textSecondary,
                                      ),
                                      Gap(4.w),
                                      Text(
                                        'Added',
                                        style: AppTypography.labelSmall(
                                          textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              else
                                Icon(
                                  Icons.add_circle_outline_rounded,
                                  color: theme.primaryColor,
                                  size: 22.sp,
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            Gap(12.h),
          ],
        ),
      ),
    );
  }
}
