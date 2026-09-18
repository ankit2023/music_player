import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import '../../config/routes/app_routes.dart';
import '../../core/native/audio_query_channel.dart';
import '../../core/utils/di_injector.dart';
import '../../data/repositories/audio_repository.dart';
import '../../logic/audio/audio_library_cubit.dart';
import 'widgets/permission_card.dart';
import 'widgets/permission_header.dart';

class PermissionScreen extends StatefulWidget {
  const PermissionScreen({super.key});

  @override
  State<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends State<PermissionScreen> {
  bool _audioGranted = false;
  bool _notificationsGranted = false;
  bool _batteryGranted = false;

  @override
  void initState() {
    super.initState();
    _checkInitialPermissions();
  }

  Future<void> _checkInitialPermissions() async {
    final repo = sl<AudioRepository>();
    final status = await repo.checkPermission();
    if (mounted) {
      setState(() {
        _audioGranted = (status == AudioPermissionStatus.granted);
      });
      if (_audioGranted) {
        context.read<AudioLibraryCubit>().loadLibrary();
      }
    }
  }

  Future<void> _toggleAudioPermission() async {
    final repo = sl<AudioRepository>();
    if (_audioGranted) {
      // Already granted; open settings to manage
      await repo.openAppSettings();
      await _checkInitialPermissions();
    } else {
      final status = await repo.requestPermission();
      if (status == AudioPermissionStatus.granted) {
        if (mounted) {
          setState(() => _audioGranted = true);
          await context.read<AudioLibraryCubit>().loadLibrary();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Audio storage permission granted!'),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        }
      } else if (status == AudioPermissionStatus.permanentlyDenied) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text(
                'Permission permanently denied. Please grant permission in App Settings.',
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
    }
  }

  Future<void> _onContinue() async {
    final repo = sl<AudioRepository>();
    if (!_audioGranted) {
      final status = await repo.requestPermission();
      if (status == AudioPermissionStatus.granted) {
        if (mounted) {
          setState(() => _audioGranted = true);
          await context.read<AudioLibraryCubit>().loadLibrary();
          if (mounted) {
            context.goToHome();
          }
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text(
                'Audio storage permission is required to browse and play your music files.',
              ),
              action: status == AudioPermissionStatus.permanentlyDenied
                  ? SnackBarAction(
                      label: 'Settings',
                      onPressed: () => repo.openAppSettings(),
                    )
                  : null,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } else {
      await context.read<AudioLibraryCubit>().loadLibrary();
      if (mounted) {
        context.goToHome();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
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
                  children: [
                    PermissionCard(
                      title: 'Audio & Media Files',
                      description:
                          'Required to scan your device storage for local songs, playlists, and album metadata via Android MediaStore.',
                      icon: Icons.audio_file_rounded,
                      isGranted: _audioGranted,
                      onToggle: _toggleAudioPermission,
                    ),
                    PermissionCard(
                      title: 'Playback Notifications',
                      description:
                          'Required to show the interactive lock-screen player and notification controls while music plays.',
                      icon: Icons.notifications_active_rounded,
                      isGranted: _notificationsGranted,
                      onToggle: () => setState(
                          () => _notificationsGranted = !_notificationsGranted),
                    ),
                    PermissionCard(
                      title: 'Background Playback',
                      description:
                          'Prevents system battery savers from interrupting your music when your screen is turned off.',
                      icon: Icons.battery_charging_full_rounded,
                      isGranted: _batteryGranted,
                      onToggle: () =>
                          setState(() => _batteryGranted = !_batteryGranted),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _onContinue,
                  child: Text(_audioGranted
                      ? 'Continue to SoundWave'
                      : 'Grant Permission & Continue'),
                ),
              ),
              Gap(16.h),
            ],
          ),
        ),
      ),
    );
  }
}
