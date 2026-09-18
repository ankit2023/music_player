import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import '../../config/theme/app_colors.dart';
import '../../config/theme/app_typography.dart';
import '../../data/models/song_model.dart';

class RenameSongDialog extends StatefulWidget {
  final SongModel song;
  final Function(String newTitle) onConfirm;

  const RenameSongDialog({
    super.key,
    required this.song,
    required this.onConfirm,
  });

  static Future<void> show(
    BuildContext context, {
    required SongModel song,
    required Function(String newTitle) onConfirm,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) => RenameSongDialog(
        song: song,
        onConfirm: onConfirm,
      ),
    );
  }

  @override
  State<RenameSongDialog> createState() => _RenameSongDialogState();
}

class _RenameSongDialogState extends State<RenameSongDialog> {
  late TextEditingController _controller;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.song.title);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      final text = _controller.text.trim();
      Navigator.of(context).pop();
      widget.onConfirm(text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textPrimary =
        theme.textTheme.bodyLarge?.color ?? AppColors.darkTextPrimary;
    final textSecondary =
        theme.textTheme.bodyMedium?.color ?? AppColors.darkTextSecondary;

    return AlertDialog(
      backgroundColor: theme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24.r),
      ),
      title: Row(
        children: [
          Container(
            padding: EdgeInsets.all(8.r),
            decoration: BoxDecoration(
              color: theme.primaryColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Icon(
              Icons.drive_file_rename_outline_rounded,
              color: theme.primaryColor,
              size: 22.sp,
            ),
          ),
          Gap(12.w),
          Expanded(
            child: Text(
              'Rename Audio',
              style: AppTypography.titleLarge(textPrimary),
            ),
          ),
        ],
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Update file title and storage name on disk:',
              style: AppTypography.bodySmall(textSecondary),
            ),
            Gap(12.h),
            TextFormField(
              controller: _controller,
              autofocus: true,
              style: AppTypography.bodyLarge(textPrimary),
              decoration: InputDecoration(
                filled: true,
                fillColor: theme.scaffoldBackgroundColor,
                hintText: 'Enter new song title',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14.r),
                  borderSide: BorderSide(color: theme.dividerColor),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14.r),
                  borderSide: BorderSide(color: theme.primaryColor, width: 1.5),
                ),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 16.w,
                  vertical: 14.h,
                ),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Filename cannot be blank';
                }
                if (value.contains('/') || value.contains('\\')) {
                  return 'Filename cannot contain / or \\';
                }
                return null;
              },
              onFieldSubmitted: (_) => _submit(),
            ),
            Gap(8.h),
            Text(
              'Path: ${widget.song.path}',
              style: AppTypography.labelSmall(textSecondary),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
      actionsPadding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 14.h),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            'Cancel',
            style: AppTypography.titleSmall(textSecondary),
          ),
        ),
        ElevatedButton(
          onPressed: _submit,
          style: ElevatedButton.styleFrom(
            padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 10.h),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12.r),
            ),
          ),
          child: const Text('Rename'),
        ),
      ],
    );
  }
}
