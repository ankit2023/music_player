import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';

import '../../../config/theme/app_colors.dart';
import '../../../config/theme/app_typography.dart';
import '../../../logic/audio/audio_player_handler.dart';

class SongProgressBar extends StatefulWidget {
  final AudioPlayerHandler audioHandler;
  final double initialDuration;

  const SongProgressBar({
    super.key,
    required this.audioHandler,
    this.initialDuration = 180.0,
  });

  @override
  State<SongProgressBar> createState() => _SongProgressBarState();
}

class _SongProgressBarState extends State<SongProgressBar> {
  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration?>? _durSub;
  double _position = 0.0;
  double _duration = 180.0;
  double? _dragValue;

  @override
  void initState() {
    super.initState();
    _duration = widget.initialDuration > 0 ? widget.initialDuration : 180.0;
    _position = widget.audioHandler.player.position.inMilliseconds / 1000.0;

    _posSub = widget.audioHandler.player.positionStream.listen((pos) {
      if (mounted && _dragValue == null) {
        setState(() {
          _position = pos.inMilliseconds / 1000.0;
        });
      }
    });

    _durSub = widget.audioHandler.player.durationStream.listen((dur) {
      if (mounted && dur != null && dur.inSeconds > 0) {
        setState(() {
          _duration = dur.inMilliseconds / 1000.0;
        });
      }
    });
  }

  @override
  void didUpdateWidget(covariant SongProgressBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialDuration > 0 &&
        widget.initialDuration != oldWidget.initialDuration) {
      setState(() {
        _duration = widget.initialDuration;
      });
    }
  }

  @override
  void dispose() {
    _posSub?.cancel();
    _durSub?.cancel();
    super.dispose();
  }

  String _formatSeconds(int totalSec) {
    final minutes = (totalSec ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSec % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textSecondary =
        theme.textTheme.bodyMedium?.color ?? AppColors.darkTextSecondary;

    final current = _dragValue ?? _position;
    final progressRatio = _duration > 0
        ? (current / _duration).clamp(0.0, 1.0)
        : 0.0;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 24.w),
      child: Column(
        children: [
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 4.h,
              thumbShape: RoundSliderThumbShape(enabledThumbRadius: 6.r),
              overlayShape: RoundSliderOverlayShape(overlayRadius: 14.r),
              activeTrackColor: theme.primaryColor,
              inactiveTrackColor: theme.dividerColor,
              thumbColor: theme.primaryColor,
            ),
            child: Slider(
              value: progressRatio,
              onChanged: (val) {
                setState(() {
                  _dragValue = val * _duration;
                });
              },
              onChangeEnd: (val) {
                final targetSeconds = val * _duration;
                widget.audioHandler.seek(
                  Duration(milliseconds: (targetSeconds * 1000).toInt()),
                );
                setState(() {
                  _dragValue = null;
                  _position = targetSeconds;
                });
              },
            ),
          ),
          Gap(2.h),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 8.w),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _formatSeconds(current.toInt()),
                  style: AppTypography.labelSmall(textSecondary),
                ),
                Text(
                  _formatSeconds(_duration.toInt()),
                  style: AppTypography.labelSmall(textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
