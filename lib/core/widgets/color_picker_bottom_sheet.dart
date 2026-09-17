import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import '../../config/theme/app_colors.dart';
import '../../config/theme/app_typography.dart';
import '../utils/di_injector.dart';
import '../../logic/theme/theme_cubit.dart';

class ColorPickerBottomSheet extends StatelessWidget {
  final Color currentColor;

  const ColorPickerBottomSheet({
    super.key,
    required this.currentColor,
  });

  static Future<void> show(BuildContext context, Color currentColor) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (_) => ColorPickerBottomSheet(currentColor: currentColor),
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
            Gap(20.h),
            Text(
              'Select Accent Color',
              style: AppTypography.titleLarge(textPrimary),
            ),
            Gap(6.h),
            Text(
              'Customize the look and feel of controls, highlights, and buttons.',
              style: AppTypography.bodySmall(textSecondary),
            ),
            Gap(20.h),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                crossAxisSpacing: 14.w,
                mainAxisSpacing: 14.h,
                childAspectRatio: 1.1,
              ),
              itemCount: AppColors.primaryOptions.length,
              itemBuilder: (context, index) {
                final color = AppColors.primaryOptions[index];
                final name = AppColors.primaryOptionNames[index];
                final isSelected =
                    color.toARGB32() == currentColor.toARGB32();

                return GestureDetector(
                  onTap: () {
                    sl<ThemeCubit>().changePrimaryColor(color);
                    Navigator.of(context).pop();
                  },
                  child: Column(
                    children: [
                      Container(
                        width: 44.r,
                        height: 44.r,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: isSelected
                              ? Border.all(color: Colors.white, width: 3)
                              : null,
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: color.withValues(alpha: 0.5),
                                    blurRadius: 10,
                                    spreadRadius: 2,
                                  )
                                ]
                              : null,
                        ),
                        child: isSelected
                            ? const Icon(Icons.check_rounded,
                                color: Colors.white, size: 22)
                            : null,
                      ),
                      Gap(4.h),
                      Text(
                        name,
                        style: AppTypography.labelSmall(textSecondary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                );
              },
            ),
            Gap(12.h),
          ],
        ),
      ),
    );
  }
}
