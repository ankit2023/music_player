import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';

import '../../../config/routes/app_routes.dart';
import '../../../config/theme/app_colors.dart';
import '../../../config/theme/app_typography.dart';
import '../../../core/utils/di_injector.dart';
import '../../../core/widgets/song_artwork_widget.dart';
import '../../../data/models/song_model.dart';
import '../../../logic/audio/audio_library_cubit.dart';
import '../../../logic/audio/audio_player_handler.dart';

class MiniPlayerBar extends StatelessWidget {
  final SongModel? song;

  const MiniPlayerBar({super.key, this.song});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textPrimary =
        theme.textTheme.bodyLarge?.color ?? AppColors.darkTextPrimary;
    final textSecondary =
        theme.textTheme.bodyMedium?.color ?? AppColors.darkTextSecondary;
    final audioHandler = sl<AudioPlayerHandler>();

    return StreamBuilder<SongModel?>(
      stream: audioHandler.currentSongStream,
      initialData: audioHandler.currentSong,
      builder: (context, songSnapshot) {
        final librarySongs = context
            .watch<AudioLibraryCubit>()
            .state
            .filteredSongs;
        final currentSong =
            songSnapshot.data ??
            song ??
            (librarySongs.isNotEmpty ? librarySongs.first : null);

        if (currentSong == null) {
          return const SizedBox.shrink();
        }

        return StreamBuilder<PlaybackState>(
          stream: audioHandler.playbackState,
          initialData: audioHandler.playbackState.value,
          builder: (context, playbackSnapshot) {
            final isPlaying = playbackSnapshot.data?.playing ?? false;

            return GestureDetector(
              onTap: () => context.goToSongDetails(currentSong),
              child: Container(
                margin: EdgeInsets.symmetric(horizontal: 6.w, vertical: 4.h),
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(18.r),
                  border: Border.all(color: theme.dividerColor, width: 1),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    // Artwork with Thumbnail support
                    SongArtworkWidget(
                      song: currentSong,
                      size: 44.r,
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    Gap(12.w),
                    // Title & Artist
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            currentSong.title,
                            style: AppTypography.titleSmall(textPrimary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Gap(2.h),
                          Text(
                            currentSong.artist,
                            style: AppTypography.bodySmall(textSecondary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    // Play/Pause Control
                    GestureDetector(
                      onTap: () {
                        if (audioHandler.currentSong == null) {
                          audioHandler.playSong(
                            currentSong,
                            queue: librarySongs,
                          );
                        } else {
                          audioHandler.togglePlayPause();
                        }
                      },
                      child: Container(
                        padding: EdgeInsets.all(8.r),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: theme.primaryColor,
                        ),
                        child: Icon(
                          isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 24.sp,
                        ),
                      ),
                    ),
                    Gap(4.w),
                    // Skip Next Control
                    IconButton(
                      icon: Icon(
                        Icons.skip_next_rounded,
                        color: textPrimary,
                        size: 26.sp,
                      ),
                      onPressed: () => audioHandler.skipToNext(),
                      constraints: const BoxConstraints(),
                      padding: EdgeInsets.all(6.r),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
