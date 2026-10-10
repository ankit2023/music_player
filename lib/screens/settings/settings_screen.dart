import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/theme/app_colors.dart';
import '../../config/theme/app_typography.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/di_injector.dart';
import '../../core/widgets/color_picker_bottom_sheet.dart';
import '../../logic/audio/audio_library_cubit.dart';
import '../../logic/audio/audio_library_state.dart';
import '../../logic/theme/theme_cubit.dart';
import '../../logic/theme/theme_state.dart';
import 'widgets/folder_filter_bottom_sheet.dart';
import 'widgets/settings_section_header.dart';
import 'widgets/settings_theme_selector.dart';
import 'widgets/settings_tile.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  PackageInfo? _packageInfo;

  @override
  void initState() {
    super.initState();
    _loadPackageInfo();
  }

  Future<void> _loadPackageInfo() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted) {
        setState(() {
          _packageInfo = info;
        });
      }
    } catch (_) {}
  }

  String _formatDurationLabel(int seconds) {
    if (seconds <= 0) return '0 sec (Show all audio files)';
    if (seconds < 60) return '$seconds sec (Audio under $seconds sec hidden)';
    final mins = seconds ~/ 60;
    final remSecs = seconds % 60;
    if (remSecs == 0) {
      return '$mins min (Audio under $mins min hidden)';
    }
    return '$mins min $remSecs sec (Audio under $mins min $remSecs sec hidden)';
  }

  Future<void> _openPrivacyPolicy() async {
    final uri = Uri.parse(AppConstants.privacyPolicyUrl);
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        await launchUrl(uri, mode: LaunchMode.platformDefault);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open privacy policy URL.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _rateOnPlayStore() async {
    final packageName =
        _packageInfo?.packageName ?? AppConstants.defaultPackageName;
    final marketUri = Uri.parse('market://details?id=$packageName');
    final webUri = Uri.parse(
      'https://play.google.com/store/apps/details?id=$packageName',
    );

    try {
      final launched = await launchUrl(
        marketUri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        await launchUrl(webUri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      try {
        await launchUrl(webUri, mode: LaunchMode.externalApplication);
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not open Google Play Store.'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
  }

  Future<void> _shareApp() async {
    final packageName =
        _packageInfo?.packageName ?? AppConstants.defaultPackageName;
    final playStoreUrl =
        'https://play.google.com/store/apps/details?id=$packageName';
    final shareText =
        'Check out ${AppConstants.appName}! Enjoy seamless music playback and offline listening: $playStoreUrl';

    final box = context.findRenderObject() as RenderBox?;
    final origin = box != null
        ? (box.localToGlobal(Offset.zero) & box.size)
        : null;

    try {
      await SharePlus.instance.share(
        ShareParams(
          text: shareText,
          subject: 'Share ${AppConstants.appName}',
          sharePositionOrigin: origin,
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to share app at this moment.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textPrimary =
        theme.textTheme.bodyLarge?.color ?? AppColors.darkTextPrimary;
    final textSecondary =
        theme.textTheme.bodyMedium?.color ?? AppColors.darkTextSecondary;

    final versionString = _packageInfo != null
        ? 'v${_packageInfo!.version} (Build ${_packageInfo!.buildNumber})'
        : 'Loading version...';

    return Scaffold(
      appBar: AppBar(
        title: Text('Settings', style: AppTypography.titleLarge(textPrimary)),
      ),
      body: BlocBuilder<ThemeCubit, ThemeState>(
        bloc: sl<ThemeCubit>(),
        builder: (context, themeState) {
          return BlocBuilder<AudioLibraryCubit, AudioLibraryState>(
            builder: (context, libraryState) {
              final cubit = context.read<AudioLibraryCubit>();
              final excludedFoldersCount = libraryState.excludedFolders.length;

              return ListView(
                padding: EdgeInsets.symmetric(vertical: 8.h),
                children: [
                  const SettingsSectionHeader(title: 'Appearance & Style'),
                  SettingsThemeSelector(currentMode: themeState.themeMode),
                  Gap(12.h),
                  SettingsTile(
                    title: 'Primary Accent Color',
                    subtitle: 'Customize player highlights and buttons',
                    leadingIcon: Icons.palette_rounded,
                    trailing: Container(
                      width: 38.r,
                      height: 38.r,
                      decoration: BoxDecoration(
                        color: themeState.primaryColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    onTap: () => ColorPickerBottomSheet.show(
                      context,
                      themeState.primaryColor,
                    ),
                  ),

                  const SettingsSectionHeader(
                    title: 'Audio Filtering & Library',
                  ),

                  Container(
                    margin: EdgeInsets.symmetric(
                      horizontal: 16.w,
                      vertical: 4.h,
                    ),
                    padding: EdgeInsets.all(16.r),
                    decoration: BoxDecoration(
                      color: theme.cardColor,
                      borderRadius: BorderRadius.circular(16.r),
                      border: Border.all(color: theme.dividerColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: EdgeInsets.all(8.r),
                              decoration: BoxDecoration(
                                color: theme.primaryColor.withValues(
                                  alpha: 0.12,
                                ),
                                borderRadius: BorderRadius.circular(10.r),
                              ),
                              child: Icon(
                                Icons.timelapse_rounded,
                                color: theme.primaryColor,
                                size: 22.sp,
                              ),
                            ),
                            Gap(12.w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Duration Filter Slider',
                                    style: AppTypography.titleSmall(
                                      textPrimary,
                                    ),
                                  ),
                                  Gap(2.h),
                                  Text(
                                    _formatDurationLabel(
                                      libraryState.minDurationSeconds,
                                    ),
                                    style: AppTypography.bodySmall(
                                      textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        Gap(10.h),
                        Row(
                          children: [
                            Text(
                              '0s',
                              style: AppTypography.labelSmall(textSecondary),
                            ),
                            Expanded(
                              child: SliderTheme(
                                data: SliderTheme.of(context).copyWith(
                                  activeTrackColor: theme.primaryColor,
                                  inactiveTrackColor: theme.dividerColor,
                                  thumbColor: theme.primaryColor,
                                  overlayColor: theme.primaryColor.withValues(
                                    alpha: 0.2,
                                  ),
                                  trackHeight: 4.h,
                                ),
                                child: Slider(
                                  value: libraryState.minDurationSeconds
                                      .toDouble()
                                      .clamp(0.0, 300.0),
                                  min: 0.0,
                                  max: 300.0,
                                  divisions: 60,
                                  onChanged: (val) {
                                    cubit.setMinDuration(val.toInt());
                                  },
                                ),
                              ),
                            ),
                            Text(
                              '5m',
                              style: AppTypography.labelSmall(textSecondary),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  SettingsTile(
                    title: 'Folder Filter',
                    subtitle: excludedFoldersCount == 0
                        ? 'All detected music folders are visible'
                        : '$excludedFoldersCount folder(s) hidden from library',
                    leadingIcon: Icons.folder_copy_outlined,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (excludedFoldersCount > 0)
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 8.w,
                              vertical: 2.h,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.error.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(10.r),
                            ),
                            child: Text(
                              '$excludedFoldersCount Hidden',
                              style: AppTypography.labelSmall(AppColors.error)
                                  .copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                        Gap(4.w),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: textSecondary,
                          size: 20.sp,
                        ),
                      ],
                    ),
                    onTap: () => FolderFilterBottomSheet.show(context),
                  ),

                  const SettingsSectionHeader(title: 'Feedback & Support'),
                  SettingsTile(
                    title: 'Rate on Play Store',
                    subtitle: 'Show your support with a 5-star rating',
                    leadingIcon: Icons.star_rounded,
                    trailing: Icon(
                      Icons.open_in_new_rounded,
                      color: textSecondary,
                      size: 18.sp,
                    ),
                    onTap: _rateOnPlayStore,
                  ),
                  SettingsTile(
                    title: 'Share App',
                    subtitle:
                        'Share ${AppConstants.appName} with friends and family',
                    leadingIcon: Icons.share_rounded,
                    onTap: _shareApp,
                  ),

                  const SettingsSectionHeader(title: 'About & Legal'),
                  SettingsTile(
                    title: 'Privacy Policy',
                    subtitle: 'View our official privacy policy online',
                    leadingIcon: Icons.privacy_tip_outlined,
                    trailing: Icon(
                      Icons.open_in_new_rounded,
                      color: textSecondary,
                      size: 18.sp,
                    ),
                    onTap: _openPrivacyPolicy,
                  ),
                  SettingsTile(
                    title: 'App Version & Licenses',
                    subtitle: versionString,
                    leadingIcon: Icons.info_outline_rounded,
                    onTap: () => showLicensePage(
                      context: context,
                      applicationName: AppConstants.appName,
                      applicationVersion: _packageInfo?.version ?? '2.0.0',
                      applicationLegalese:
                          'Developed by ${AppConstants.developerName}',
                    ),
                  ),
                  Gap(40.h),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
