import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';

import '../../../config/theme/app_colors.dart';
import '../../../config/theme/app_typography.dart';
import '../../../logic/audio/audio_library_cubit.dart';
import '../../../logic/audio/audio_library_state.dart';

class FolderFilterBottomSheet extends StatelessWidget {
  const FolderFilterBottomSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const FolderFilterBottomSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textPrimary =
        theme.textTheme.bodyLarge?.color ?? AppColors.darkTextPrimary;
    final textSecondary =
        theme.textTheme.bodyMedium?.color ?? AppColors.darkTextSecondary;

    return BlocBuilder<AudioLibraryCubit, AudioLibraryState>(
      builder: (context, state) {
        final cubit = context.read<AudioLibraryCubit>();
        final folders = state.availableFolders;
        final excluded = state.excludedFolders;

        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.75,
          ),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
          ),
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: theme.dividerColor,
                    borderRadius: BorderRadius.circular(2.r),
                  ),
                ),
              ),
              Gap(16.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Filter Audio Folders',
                          style: AppTypography.titleLarge(textPrimary),
                        ),
                        Gap(4.h),
                        Text(
                          'Uncheck folders to hide their songs from your library',
                          style: AppTypography.bodySmall(textSecondary),
                        ),
                      ],
                    ),
                  ),
                  if (excluded.isNotEmpty)
                    TextButton(
                      onPressed: () {
                        for (final f in List<String>.from(excluded)) {
                          cubit.toggleFolderExcluded(f);
                        }
                      },
                      child: Text(
                        'Show All',
                        style: AppTypography.labelMedium(theme.primaryColor),
                      ),
                    ),
                ],
              ),
              Gap(16.h),
              if (folders.isEmpty)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 32.h),
                  child: Center(
                    child: Text(
                      'No music folders detected yet.\nScan library to discover folders.',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyMedium(textSecondary),
                    ),
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: folders.length,
                    separatorBuilder: (_, _) => Divider(
                      height: 1,
                      color: theme.dividerColor.withValues(alpha: 0.5),
                    ),
                    itemBuilder: (context, index) {
                      final folder = folders[index];
                      final isHidden = excluded.contains(folder);
                      final folderName = folder.split('/').last.isNotEmpty
                          ? folder.split('/').last
                          : folder;

                      return ListTile(
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 4.w,
                          vertical: 2.h,
                        ),
                        leading: Container(
                          padding: EdgeInsets.all(8.r),
                          decoration: BoxDecoration(
                            color: isHidden
                                ? theme.dividerColor.withValues(alpha: 0.2)
                                : theme.primaryColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10.r),
                          ),
                          child: Icon(
                            isHidden
                                ? Icons.folder_off_rounded
                                : Icons.folder_rounded,
                            color: isHidden
                                ? textSecondary
                                : theme.primaryColor,
                            size: 22.sp,
                          ),
                        ),
                        title: Text(
                          folderName,
                          style: AppTypography.titleSmall(textPrimary),
                        ),
                        subtitle: Text(
                          folder,
                          style: AppTypography.bodySmall(textSecondary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Checkbox(
                          value: !isHidden,
                          activeColor: theme.primaryColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4.r),
                          ),
                          onChanged: (_) {
                            cubit.toggleFolderExcluded(folder);
                          },
                        ),
                        onTap: () {
                          cubit.toggleFolderExcluded(folder);
                        },
                      );
                    },
                  ),
                ),
              Gap(12.h),
            ],
          ),
        );
      },
    );
  }
}
