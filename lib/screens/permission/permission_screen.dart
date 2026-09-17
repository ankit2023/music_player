import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import '../../config/routes/app_routes.dart';
import 'widgets/permission_card.dart';
import 'widgets/permission_header.dart';

class PermissionScreen extends StatefulWidget {
  const PermissionScreen({super.key});

  @override
  State<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends State<PermissionScreen> {
  bool _audioGranted = true;
  bool _notificationsGranted = false;
  bool _batteryGranted = false;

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
                          'Required to scan your device storage for local songs, playlists, and album metadata.',
                      icon: Icons.audio_file_rounded,
                      isGranted: _audioGranted,
                      onToggle: () =>
                          setState(() => _audioGranted = !_audioGranted),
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
                  onPressed: () => context.goToHome(),
                  child: const Text('Continue to SoundWave'),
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
