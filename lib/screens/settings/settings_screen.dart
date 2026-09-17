import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import '../../config/routes/app_routes.dart';
import '../../config/theme/app_colors.dart';
import '../../config/theme/app_typography.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/di_injector.dart';
import '../../core/widgets/color_picker_bottom_sheet.dart';
import '../../logic/theme/theme_cubit.dart';
import '../../logic/theme/theme_state.dart';
import 'widgets/settings_section_header.dart';
import 'widgets/settings_theme_selector.dart';
import 'widgets/settings_tile.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _showInfoDialog(BuildContext context, String title, String content) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(ctx).cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20.r),
        ),
        title: Text(
          title,
          style: AppTypography.titleLarge(
            Theme.of(ctx).colorScheme.onSurface,
          ),
        ),
        content: Text(
          content,
          style: AppTypography.bodyMedium(
            Theme.of(ctx).textTheme.bodyMedium?.color ??
                AppColors.darkTextSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'Close',
              style: AppTypography.titleSmall(Theme.of(ctx).primaryColor),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textPrimary =
        theme.textTheme.bodyLarge?.color ?? AppColors.darkTextPrimary;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Settings',
          style: AppTypography.titleLarge(textPrimary),
        ),
      ),
      body: BlocBuilder<ThemeCubit, ThemeState>(
        bloc: sl<ThemeCubit>(),
        builder: (context, themeState) {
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
                  width: 28.r,
                  height: 28.r,
                  decoration: BoxDecoration(
                    color: themeState.primaryColor,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: themeState.primaryColor.withValues(alpha: 0.4),
                        blurRadius: 6,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                ),
                onTap: () =>
                    ColorPickerBottomSheet.show(context, themeState.primaryColor),
              ),
              const SettingsSectionHeader(title: 'App Experience & Setup'),
              SettingsTile(
                title: 'Permissions Manager',
                subtitle: 'Manage audio storage and notifications',
                leadingIcon: Icons.verified_user_outlined,
                onTap: () => context.goToPermission(),
              ),
              SettingsTile(
                title: 'Onboarding Tour',
                subtitle: 'View introduction and feature walkthrough',
                leadingIcon: Icons.explore_outlined,
                onTap: () => context.goToOnboarding(),
              ),
              const SettingsSectionHeader(title: 'About & Legal'),
              SettingsTile(
                title: 'Privacy Policy',
                subtitle: 'How SoundWave protects your personal data',
                leadingIcon: Icons.privacy_tip_outlined,
                onTap: () => _showInfoDialog(
                  context,
                  'Privacy Policy',
                  AppConstants.defaultPrivacyPolicy,
                ),
              ),
              SettingsTile(
                title: 'Terms & Conditions',
                subtitle: 'Usage guidelines and agreements',
                leadingIcon: Icons.description_outlined,
                onTap: () => _showInfoDialog(
                  context,
                  'Terms & Conditions',
                  AppConstants.defaultTermsAndConditions,
                ),
              ),
              SettingsTile(
                title: 'App Version & Licenses',
                subtitle: AppConstants.appVersion,
                leadingIcon: Icons.info_outline_rounded,
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: AppConstants.appName,
                  applicationVersion: AppConstants.appVersion,
                ),
              ),
              Gap(40.h),
            ],
          );
        },
      ),
    );
  }
}
