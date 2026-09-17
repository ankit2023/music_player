import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import '../../../config/theme/app_colors.dart';
import '../../../config/theme/app_typography.dart';
import '../../../core/widgets/song_tile.dart';
import '../../../data/models/song_model.dart';

class SongQueueSheet extends StatelessWidget {
  final List<SongModel> songs;
  final SongModel currentSong;
  final ValueChanged<SongModel> onSongSelected;

  const SongQueueSheet({
    super.key,
    required this.songs,
    required this.currentSong,
    required this.onSongSelected,
  });

  static Future<void> show(
    BuildContext context, {
    required List<SongModel> songs,
    required SongModel currentSong,
    required ValueChanged<SongModel> onSongSelected,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.72,
        child: SongQueueSheet(
          songs: songs,
          currentSong: currentSong,
          onSongSelected: onSongSelected,
        ),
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
      child: Column(
        children: [
          Gap(12.h),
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
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.w),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Up Next Queue',
                      style: AppTypography.titleLarge(textPrimary),
                    ),
                    Gap(2.h),
                    Text(
                      '${songs.length} tracks queued',
                      style: AppTypography.bodySmall(textSecondary),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          Gap(10.h),
          Divider(color: theme.dividerColor),
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
              itemCount: songs.length,
              itemBuilder: (context, index) {
                final song = songs[index];
                final isCurrent = song.id == currentSong.id;

                return SongTile(
                  song: song,
                  isPlaying: isCurrent,
                  onTap: () {
                    Navigator.of(context).pop();
                    onSongSelected(song);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
