import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../config/theme/app_colors.dart';
import '../../../logic/audio/audio_player_handler.dart';

class SongPlayerControls extends StatelessWidget {
  final bool isPlaying;
  final bool isShuffle;
  final PlayerRepeatMode repeatMode;
  final VoidCallback onPlayPause;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onToggleShuffle;
  final VoidCallback onToggleRepeat;

  const SongPlayerControls({
    super.key,
    required this.isPlaying,
    required this.isShuffle,
    required this.repeatMode,
    required this.onPlayPause,
    required this.onPrevious,
    required this.onNext,
    required this.onToggleShuffle,
    required this.onToggleRepeat,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textPrimary =
        theme.textTheme.bodyLarge?.color ?? AppColors.darkTextPrimary;
    final textSecondary =
        theme.textTheme.bodyMedium?.color ?? AppColors.darkTextSecondary;

    final IconData repeatIcon;
    final Color repeatColor;
    final String repeatTooltip;

    switch (repeatMode) {
      case PlayerRepeatMode.off:
        repeatIcon = Icons.repeat_rounded;
        repeatColor = textSecondary;
        repeatTooltip = 'No Repeat: Plays 1 time and stops (Tap for Repeat)';
        break;
      case PlayerRepeatMode.all:
        repeatIcon = Icons.repeat_rounded;
        repeatColor = theme.primaryColor;
        repeatTooltip = 'Repeat: Plays queue/playlist (Tap for Single Repeat)';
        break;
      case PlayerRepeatMode.one:
        repeatIcon = Icons.repeat_one_rounded;
        repeatColor = theme.primaryColor;
        repeatTooltip = 'Single Repeat: Loops current track (Tap for No Repeat)';
        break;
    }

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 24.w),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          IconButton(
            icon: Icon(
              Icons.shuffle_rounded,
              color: isShuffle ? theme.primaryColor : textSecondary,
              size: 24.sp,
            ),
            tooltip: isShuffle ? 'Shuffle On' : 'Shuffle Off',
            onPressed: onToggleShuffle,
          ),
          IconButton(
            icon: Icon(
              Icons.skip_previous_rounded,
              color: textPrimary,
              size: 38.sp,
            ),
            tooltip: 'Previous Track',
            onPressed: onPrevious,
          ),
          // Big Play/Pause Button
          GestureDetector(
            onTap: onPlayPause,
            child: Container(
              width: 72.r,
              height: 72.r,
              decoration: BoxDecoration(
                color: theme.primaryColor,
                shape: BoxShape.circle,
              ),
              child: Icon(
                isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                color: Colors.white,
                size: 40.sp,
              ),
            ),
          ),
          IconButton(
            icon: Icon(
              Icons.skip_next_rounded,
              color: textPrimary,
              size: 38.sp,
            ),
            tooltip: 'Next Track',
            onPressed: onNext,
          ),
          IconButton(
            icon: Icon(repeatIcon, color: repeatColor, size: 26.sp),
            tooltip: repeatTooltip,
            onPressed: onToggleRepeat,
          ),
        ],
      ),
    );
  }
}
