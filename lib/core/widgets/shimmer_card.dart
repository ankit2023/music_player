import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shimmer/shimmer.dart';
import '../../config/theme/app_colors.dart';

class ShimmerCard extends StatelessWidget {
  final double? width;
  final double height;
  final double borderRadius;
  final bool isPlaylistStyle;

  const ShimmerCard({
    super.key,
    this.width,
    required this.height,
    this.borderRadius = 16,
    this.isPlaylistStyle = false,
  });

  const ShimmerCard.songTile({
    super.key,
    this.width,
    this.height = 72,
    this.borderRadius = 16,
  }) : isPlaylistStyle = false;

  const ShimmerCard.playlistTile({
    super.key,
    this.width,
    this.height = 84,
    this.borderRadius = 16,
  }) : isPlaylistStyle = true;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor =
        isDark ? AppColors.darkShimmerBase : AppColors.lightShimmerBase;
    final highlightColor =
        isDark ? AppColors.darkShimmerHighlight : AppColors.lightShimmerHighlight;

    return Shimmer.fromColors(
      baseColor: baseColor,
      highlightColor: highlightColor,
      child: Container(
        width: width ?? double.infinity,
        height: height.h,
        margin: EdgeInsets.symmetric(vertical: 6.h),
        padding: EdgeInsets.all(12.r),
        decoration: BoxDecoration(
          color: baseColor,
          borderRadius: BorderRadius.circular(borderRadius.r),
        ),
        child: Row(
          children: [
            Container(
              width: (isPlaylistStyle ? 60 : 48).r,
              height: (isPlaylistStyle ? 60 : 48).r,
              decoration: BoxDecoration(
                color: highlightColor,
                borderRadius: BorderRadius.circular(12.r),
              ),
            ),
            SizedBox(width: 14.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 140.w,
                    height: 14.h,
                    decoration: BoxDecoration(
                      color: highlightColor,
                      borderRadius: BorderRadius.circular(6.r),
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Container(
                    width: 90.w,
                    height: 11.h,
                    decoration: BoxDecoration(
                      color: highlightColor,
                      borderRadius: BorderRadius.circular(6.r),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 30.w,
              height: 12.h,
              decoration: BoxDecoration(
                color: highlightColor,
                borderRadius: BorderRadius.circular(6.r),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
