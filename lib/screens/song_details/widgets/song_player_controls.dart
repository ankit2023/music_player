import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../config/theme/app_colors.dart';

class SongPlayerControls extends StatelessWidget {
  final bool isPlaying;
  final bool isShuffle;
  final bool isRepeat;
  final VoidCallback onPlayPause;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onToggleShuffle;
  final VoidCallback onToggleRepeat;

  const SongPlayerControls({
    super.key,
    required this.isPlaying,
    required this.isShuffle,
    required this.isRepeat,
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
            onPressed: onToggleShuffle,
          ),
          IconButton(
            icon: Icon(
              Icons.skip_previous_rounded,
              color: textPrimary,
              size: 38.sp,
            ),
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
                boxShadow: [
                  BoxShadow(
                    color: theme.primaryColor.withValues(alpha: 0.45),
                    blurRadius: 20,
                    spreadRadius: 2,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(
                isPlaying
                    ? Icons.pause_rounded
                    : Icons.play_arrow_rounded,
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
            onPressed: onNext,
          ),
          IconButton(
            icon: Icon(
              isRepeat ? Icons.repeat_one_rounded : Icons.repeat_rounded,
              color: isRepeat ? theme.primaryColor : textSecondary,
              size: 24.sp,
            ),
            onPressed: onToggleRepeat,
          ),
        ],
      ),
    );
  }
}
