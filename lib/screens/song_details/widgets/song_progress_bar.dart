import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import '../../../config/theme/app_colors.dart';
import '../../../config/theme/app_typography.dart';

class SongProgressBar extends StatelessWidget {
  final double currentPosition;
  final double totalDuration;
  final ValueChanged<double> onSeek;

  const SongProgressBar({
    super.key,
    required this.currentPosition,
    required this.totalDuration,
    required this.onSeek,
  });

  String _formatSeconds(int totalSec) {
    final minutes = (totalSec ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSec % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textSecondary =
        theme.textTheme.bodyMedium?.color ?? AppColors.darkTextSecondary;

    final progressRatio =
        totalDuration > 0 ? (currentPosition / totalDuration).clamp(0.0, 1.0) : 0.0;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 24.w),
      child: Column(
        children: [
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 4.h,
              thumbShape: RoundSliderThumbShape(enabledThumbRadius: 6.r),
              overlayShape: RoundSliderOverlayShape(overlayRadius: 14.r),
            ),
            child: Slider(
              value: progressRatio,
              onChanged: (val) => onSeek(val * totalDuration),
            ),
          ),
          Gap(2.h),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 8.w),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _formatSeconds(currentPosition.toInt()),
                  style: AppTypography.labelSmall(textSecondary),
                ),
                Text(
                  _formatSeconds(totalDuration.toInt()),
                  style: AppTypography.labelSmall(textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
