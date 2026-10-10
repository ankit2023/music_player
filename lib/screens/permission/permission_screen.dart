import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';

import '../../config/routes/app_routes.dart';
import '../../config/theme/app_colors.dart';
import '../../config/theme/app_typography.dart';
import '../../core/constants/app_constants.dart';
import '../../core/native/audio_query_channel.dart';
import '../../core/utils/di_injector.dart';
import '../../core/widgets/banner_ad_widget.dart';
import '../../data/repositories/audio_repository.dart';
import '../../logic/audio/audio_library_cubit.dart';
import 'widgets/permission_card.dart';
import 'widgets/permission_header.dart';

class PermissionScreen extends StatefulWidget {
  const PermissionScreen({super.key});

  @override
  State<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends State<PermissionScreen>
    with WidgetsBindingObserver {
  bool _audioGranted = false;
  bool _notificationsGranted = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkPermissions();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkPermissions();
    }
  }

  Future<void> _checkPermissions() async {
    final repo = sl<AudioRepository>();
    final details = await repo.checkPermissionDetails();
    if (mounted) {
      setState(() {
        _audioGranted = details.audioGranted;
        _notificationsGranted = details.notificationsGranted;
      });

      if (_audioGranted) {
        context.read<AudioLibraryCubit>().loadLibrary();
      }
    }
  }

  Future<void> _handleGrantPermission() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    final repo = sl<AudioRepository>();

    try {
      final status = await repo.requestPermission();
      final details = await repo.checkPermissionDetails();

      if (mounted) {
        setState(() {
          _audioGranted = details.audioGranted;
          _notificationsGranted = details.notificationsGranted;
        });
      }

      if (status == AudioPermissionStatus.granted) {
        if (mounted) {
          await context.read<AudioLibraryCubit>().loadLibrary();
          if (mounted) {
            context.goToHome();
          }
        }
      } else if (status == AudioPermissionStatus.permanentlyDenied) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text(
                'Audio permission is permanently denied. Please grant permission in App Settings.',
              ),
              action: SnackBarAction(
                label: 'Settings',
                onPressed: () => repo.openAppSettings(),
              ),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Audio storage permission was not granted.'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to request permission: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _onProceed() async {
    if (!_audioGranted) {
      await _handleGrantPermission();
      return;
    }

    await context.read<AudioLibraryCubit>().loadLibrary();
    if (mounted) {
      context.goToHome();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textSecondary =
        theme.textTheme.bodyMedium?.color ?? AppColors.darkTextSecondary;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.popBack(),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.w),
          child: Column(
            children: [
              Gap(10.h),
              const PermissionHeader(),
              Gap(24.h),
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  children: [
                    PermissionCard(
                      title: 'Audio & Music Library',
                      description: 'Required to scan, read, and play all your local audio tracks and album metadata.',
                      icon: Icons.audio_file_rounded,
                      isGranted: _audioGranted,
                      badgeText: _audioGranted ? 'Granted' : 'Required',
                    ),
                    PermissionCard(
                      title: 'Playback Notifications',
                      description: 'Optional. Required to show player controls and playback status on the lock screen and notification tray.',
                      icon: Icons.notifications_active_rounded,
                      isGranted: _notificationsGranted,
                      badgeText: _notificationsGranted ? 'Granted' : 'Optional',
                    ),
                    Gap(14.h),
                    Container(
                      padding: EdgeInsets.all(14.r),
                      decoration: BoxDecoration(
                        color: _audioGranted
                            ? AppColors.success.withValues(alpha: 0.1)
                            : theme.primaryColor.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(16.r),
                        border: Border.all(
                          color: _audioGranted
                              ? AppColors.success.withValues(alpha: 0.3)
                              : theme.primaryColor.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _audioGranted
                                ? Icons.verified_rounded
                                : Icons.info_outline_rounded,
                            color: _audioGranted
                                ? AppColors.success
                                : theme.primaryColor,
                            size: 22.sp,
                          ),
                          Gap(12.w),
                          Expanded(
                            child: Text(
                              _audioGranted
                                  ? 'Required audio permission is granted. You can proceed to ${AppConstants.appName}.'
                                  : 'Audio storage permission is required to browse and play your songs.',
                              style: AppTypography.bodySmall(textSecondary),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Gap(16.h),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _onProceed,
                  style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.symmetric(vertical: 16.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16.r),
                    ),
                  ),
                  child: _isLoading
                      ? SizedBox(
                          width: 22.r,
                          height: 22.r,
                          child: const CircularProgressIndicator(
                            strokeWidth: 2.5,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _audioGranted
                                  ? 'Continue to ${AppConstants.appName}'
                                  : 'Grant Audio Permission',
                              style: AppTypography.titleMedium(Colors.white),
                            ),
                            Gap(8.w),
                            Icon(
                              _audioGranted
                                  ? Icons.arrow_forward_rounded
                                  : Icons.lock_open_rounded,
                              size: 20.sp,
                              color: Colors.white,
                            ),
                          ],
                        ),
                ),
              ),
              Gap(16.h),
            ],
          ),
        ),
      ),
      bottomNavigationBar:
          const SafeArea(top: false, child: BannerAdWidget(placementId: 'permission')),
    );
  }
}
