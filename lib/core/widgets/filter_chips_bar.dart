import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import '../../config/theme/app_colors.dart';
import '../../config/theme/app_typography.dart';
import '../enums/filter_type.dart';

class FilterChipsBar extends StatelessWidget {
  final SongFilterType selectedFilter;
  final ValueChanged<SongFilterType> onFilterSelected;

  const FilterChipsBar({
    super.key,
    required this.selectedFilter,
    required this.onFilterSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textSecondary =
        theme.textTheme.bodyMedium?.color ?? AppColors.darkTextSecondary;

    return SizedBox(
      height: 38.h,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 20.w),
        itemCount: SongFilterType.values.length,
        separatorBuilder: (_, _) => Gap(8.w),
        itemBuilder: (context, index) {
          final filter = SongFilterType.values[index];
          final isSelected = filter == selectedFilter;

          return _FilterChipItem(
            label: filter.label,
            isSelected: isSelected,
            onTap: () => onFilterSelected(filter),
            primaryColor: theme.primaryColor,
            textSecondary: textSecondary,
            cardColor: theme.cardColor,
          );
        },
      ),
    );
  }
}

class _FilterChipItem extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final Color primaryColor;
  final Color textSecondary;
  final Color cardColor;

  const _FilterChipItem({
    required this.label,
    required this.isSelected,
    required this.onTap,
    required this.primaryColor,
    required this.textSecondary,
    required this.cardColor,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: isSelected ? primaryColor : cardColor,
          borderRadius: BorderRadius.circular(20.r),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: primaryColor.withValues(alpha: 0.35),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  )
                ]
              : null,
        ),
        child: Center(
          child: Text(
            label,
            style: isSelected
                ? AppTypography.labelMedium(Colors.white)
                : AppTypography.labelMedium(textSecondary),
          ),
        ),
      ),
    );
  }
}
