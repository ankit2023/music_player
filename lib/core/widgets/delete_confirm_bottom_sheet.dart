import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';

import '../../config/theme/app_colors.dart';
import '../../config/theme/app_typography.dart';

class DeleteConfirmBottomSheet extends StatelessWidget {
  final String title;
  final String message;
  final String confirmLabel;
  final VoidCallback onConfirm;
  final String? filePath;
  final String? fileSize;
  final bool isPermanent;

  const DeleteConfirmBottomSheet({
    super.key,
    required this.title,
    required this.message,
    this.confirmLabel = 'Delete Permanently',
    required this.onConfirm,
    this.filePath,
    this.fileSize,
    this.isPermanent = true,
  });

  static Future<void> show(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Delete Permanently',
    required VoidCallback onConfirm,
    String? filePath,
    String? fileSize,
    bool isPermanent = true,
  }) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      useRootNavigator: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (_) => DeleteConfirmBottomSheet(
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        onConfirm: onConfirm,
        filePath: filePath,
        fileSize: fileSize,
        isPermanent: isPermanent,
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
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 20.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 44.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: theme.dividerColor,
                borderRadius: BorderRadius.circular(2.r),
              ),
            ),
            Gap(18.h),
            Container(
              width: 56.r,
              height: 56.r,
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.delete_forever_rounded,
                color: AppColors.error,
                size: 28.sp,
              ),
            ),
            Gap(14.h),
            Text(
              title,
              style: AppTypography.titleLarge(textPrimary),
              textAlign: TextAlign.center,
            ),
            Gap(8.h),
            Text(
              message,
              style: AppTypography.bodyMedium(textSecondary),
              textAlign: TextAlign.center,
            ),
            if (isPermanent) ...[
              Gap(12.h),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(
                    color: AppColors.error.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: AppColors.error,
                      size: 20.sp,
                    ),
                    Gap(10.w),
                    Expanded(
                      child: Text(
                        'This file will be permanently deleted from device storage (including secondary storage / SD card). It cannot be recovered.',
                        style: AppTypography.labelSmall(AppColors.error),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (filePath != null && filePath!.isNotEmpty) ...[
              Gap(10.h),
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                decoration: BoxDecoration(
                  color: theme.scaffoldBackgroundColor,
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Target File:',
                      style: AppTypography.labelSmall(textSecondary),
                    ),
                    Gap(2.h),
                    Text(
                      filePath!,
                      style: AppTypography.labelSmall(textPrimary),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (fileSize != null && fileSize!.isNotEmpty) ...[
                      Gap(2.h),
                      Text(
                        'Size: $fileSize',
                        style: AppTypography.labelSmall(textSecondary),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            Gap(20.h),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.symmetric(vertical: 14.h),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14.r),
                      ),
                      side: BorderSide(color: theme.dividerColor),
                    ),
                    child: Text(
                      'Cancel',
                      style: AppTypography.titleSmall(textPrimary),
                    ),
                  ),
                ),
                Gap(12.w),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      onConfirm();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.error,
                      padding: EdgeInsets.symmetric(vertical: 14.h),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14.r),
                      ),
                    ),
                    child: Text(
                      confirmLabel,
                      style: AppTypography.titleSmall(Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
