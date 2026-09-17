import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import '../../config/theme/app_colors.dart';
import '../../config/theme/app_typography.dart';

class PlaylistCreateBottomSheet extends StatefulWidget {
  final void Function(String name, List<Color> colors)? onCreate;

  const PlaylistCreateBottomSheet({
    super.key,
    this.onCreate,
  });

  static Future<void> show(
    BuildContext context, {
    void Function(String name, List<Color> colors)? onCreate,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: PlaylistCreateBottomSheet(onCreate: onCreate),
      ),
    );
  }

  @override
  State<PlaylistCreateBottomSheet> createState() =>
      _PlaylistCreateBottomSheetState();
}

class _PlaylistCreateBottomSheetState extends State<PlaylistCreateBottomSheet> {
  final TextEditingController _controller = TextEditingController();
  int _selectedGradientIndex = 0;

  final List<List<Color>> _presetGradients = [
    [const Color(0xFF6366F1), const Color(0xFFA855F7)],
    [const Color(0xFF06B6D4), const Color(0xFF3B82F6)],
    [const Color(0xFFEF4444), const Color(0xFFF97316)],
    [const Color(0xFF10B981), const Color(0xFF06B6D4)],
    [const Color(0xFFEC4899), const Color(0xFF8B5CF6)],
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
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
              'Create New Playlist',
              style: AppTypography.titleLarge(textPrimary),
            ),
            Gap(6.h),
            Text(
              'Give your collection a memorable name and theme.',
              style: AppTypography.bodySmall(textSecondary),
            ),
            Gap(20.h),
            TextField(
              controller: _controller,
              autofocus: true,
              style: AppTypography.bodyLarge(textPrimary),
              decoration: const InputDecoration(
                hintText: 'Enter playlist title...',
                prefixIcon: Icon(Icons.queue_music_rounded),
              ),
            ),
            Gap(18.h),
            Text(
              'Select Cover Gradient',
              style: AppTypography.labelLarge(textPrimary),
            ),
            Gap(10.h),
            SizedBox(
              height: 44.h,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _presetGradients.length,
                separatorBuilder: (_, _) => Gap(12.w),
                itemBuilder: (context, index) {
                  final isSelected = _selectedGradientIndex == index;
                  final gradient = _presetGradients[index];

                  return GestureDetector(
                    onTap: () => setState(() => _selectedGradientIndex = index),
                    child: Container(
                      width: 44.w,
                      height: 44.h,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: gradient,
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                        border: isSelected
                            ? Border.all(color: Colors.white, width: 2.5)
                            : null,
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: gradient.first.withValues(alpha: 0.5),
                                  blurRadius: 8,
                                  spreadRadius: 2,
                                )
                              ]
                            : null,
                      ),
                      child: isSelected
                          ? const Icon(Icons.check, color: Colors.white, size: 20)
                          : null,
                    ),
                  );
                },
              ),
            ),
            Gap(24.h),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  final text = _controller.text.trim();
                  if (text.isNotEmpty) {
                    widget.onCreate?.call(
                      text,
                      _presetGradients[_selectedGradientIndex],
                    );
                    Navigator.of(context).pop();
                  }
                },
                child: const Text('Create Playlist'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
