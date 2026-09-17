import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import '../../../config/theme/app_typography.dart';

class PlaylistActionButtons extends StatelessWidget {
  final VoidCallback onPlayAll;
  final VoidCallback onShuffle;

  const PlaylistActionButtons({
    super.key,
    required this.onPlayAll,
    required this.onShuffle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 8.h),
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              onPressed: onPlayAll,
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Play All'),
            ),
          ),
          Gap(12.w),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: onShuffle,
              style: OutlinedButton.styleFrom(
                padding: EdgeInsets.symmetric(vertical: 14.h),
                side: BorderSide(color: theme.dividerColor),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14.r),
                ),
              ),
              icon: Icon(
                Icons.shuffle_rounded,
                size: 20.sp,
                color: theme.colorScheme.onSurface,
              ),
              label: Text(
                'Shuffle',
                style: AppTypography.titleSmall(theme.colorScheme.onSurface),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
