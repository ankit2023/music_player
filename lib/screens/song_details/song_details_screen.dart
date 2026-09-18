import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import '../../config/routes/app_routes.dart';
import '../../config/theme/app_colors.dart';
import '../../config/theme/app_typography.dart';
import '../../core/widgets/delete_confirm_bottom_sheet.dart';
import '../../core/widgets/song_details_bottom_sheet.dart';
import '../../data/models/song_model.dart';
import '../../logic/audio/audio_library_cubit.dart';
import 'widgets/song_album_art_view.dart';
import 'widgets/song_player_controls.dart';
import 'widgets/song_progress_bar.dart';
import 'widgets/song_queue_sheet.dart';

class SongDetailsScreen extends StatefulWidget {
  final SongModel? song;

  const SongDetailsScreen({
    super.key,
    this.song,
  });

  @override
  State<SongDetailsScreen> createState() => _SongDetailsScreenState();
}

class _SongDetailsScreenState extends State<SongDetailsScreen> {
  late SongModel _currentSong;
  bool _isPlaying = true;
  bool _isShuffle = false;
  bool _isRepeat = false;
  double _currentPosition = 0.0;

  @override
  void initState() {
    super.initState();
    _currentSong = widget.song ??
        const SongModel(
          id: '0',
          title: 'Unknown Track',
          artist: 'Unknown Artist',
          album: 'Device Storage',
          duration: '00:00',
          durationInSeconds: 0,
          gradientColors: [Color(0xFF6366F1), Color(0xFFA855F7)],
        );
  }

  List<SongModel> _getQueue() {
    final cubitSongs = context.read<AudioLibraryCubit>().state.songs;
    if (cubitSongs.isNotEmpty) return cubitSongs;
    return [_currentSong];
  }

  void _onNext() {
    final queue = _getQueue();
    final currentIndex = queue.indexWhere((s) => s.id == _currentSong.id);
    final nextIndex = (currentIndex + 1) % queue.length;
    setState(() {
      _currentSong = queue[nextIndex];
      _currentPosition = 0;
    });
  }

  void _onPrevious() {
    final queue = _getQueue();
    final currentIndex = queue.indexWhere((s) => s.id == _currentSong.id);
    final prevIndex =
        currentIndex <= 0 ? queue.length - 1 : currentIndex - 1;
    setState(() {
      _currentSong = queue[prevIndex];
      _currentPosition = 0;
    });
  }

  void _openQueueSheet() {
    final queue = _getQueue();
    SongQueueSheet.show(
      context,
      songs: queue,
      currentSong: _currentSong,
      onSongSelected: (selectedSong) {
        setState(() {
          _currentSong = selectedSong;
          _currentPosition = 0;
          _isPlaying = true;
        });
      },
    );
  }

  void _showInfoSheet() {
    SongDetailsBottomSheet.show(
      context,
      song: _currentSong,
      onRename: (newName) async {
        final success = await context
            .read<AudioLibraryCubit>()
            .renameSong(_currentSong, newName);
        if (success && mounted) {
          setState(() {
            _currentSong = _currentSong.copyWith(title: newName);
          });
        }
      },
      onDelete: () {
        DeleteConfirmBottomSheet.show(
          context,
          title: 'Remove Audio File',
          message:
              'Are you sure you want to remove "${_currentSong.title}" from your device storage?',
          confirmLabel: 'Delete',
          onConfirm: () async {
            final success = await context
                .read<AudioLibraryCubit>()
                .deleteSong(_currentSong);
            if (success && mounted) {
              context.popBack();
            }
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textPrimary =
        theme.textTheme.bodyLarge?.color ?? AppColors.darkTextPrimary;
    final textSecondary =
        theme.textTheme.bodyMedium?.color ?? AppColors.darkTextSecondary;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 30),
          onPressed: () => context.popBack(),
        ),
        title: Column(
          children: [
            Text(
              'PLAYING FROM STORAGE',
              style: AppTypography.labelSmall(textSecondary).copyWith(
                letterSpacing: 1.2,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              _currentSong.album,
              style: AppTypography.labelMedium(textPrimary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline_rounded),
            tooltip: 'Audio Info & Storage Details',
            onPressed: _showInfoSheet,
          ),
          Gap(4.w),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.symmetric(vertical: 8.h),
          child: Column(
            children: [
              Gap(12.h),
              SongAlbumArtView(
                song: _currentSong,
                isPlaying: _isPlaying,
              ),
              Gap(24.h),
              // Title, Artist, & Favorite Row
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 24.w),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _currentSong.title,
                            style: AppTypography.displaySmall(textPrimary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Gap(6.h),
                          Text(
                            _currentSong.artist,
                            style: AppTypography.bodyLarge(textSecondary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        _currentSong.isFavorite
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: _currentSong.isFavorite
                            ? AppColors.error
                            : textSecondary,
                        size: 28.sp,
                      ),
                      onPressed: () {
                        context
                            .read<AudioLibraryCubit>()
                            .toggleFavorite(_currentSong);
                        setState(() {
                          _currentSong = _currentSong.copyWith(
                            isFavorite: !_currentSong.isFavorite,
                          );
                        });
                      },
                    ),
                  ],
                ),
              ),
              Gap(16.h),
              SongProgressBar(
                currentPosition: _currentPosition,
                totalDuration: _currentSong.durationInSeconds > 0
                    ? _currentSong.durationInSeconds.toDouble()
                    : 180.0,
                onSeek: (val) => setState(() => _currentPosition = val),
              ),
              Gap(16.h),
              SongPlayerControls(
                isPlaying: _isPlaying,
                isShuffle: _isShuffle,
                isRepeat: _isRepeat,
                onPlayPause: () => setState(() => _isPlaying = !_isPlaying),
                onPrevious: _onPrevious,
                onNext: _onNext,
                onToggleShuffle: () =>
                    setState(() => _isShuffle = !_isShuffle),
                onToggleRepeat: () => setState(() => _isRepeat = !_isRepeat),
              ),
              Gap(20.h),
              // Bottom Queue & Audio Quality Row
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 8.h),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 10.w, vertical: 4.h),
                        decoration: BoxDecoration(
                          color: theme.cardColor,
                          borderRadius: BorderRadius.circular(8.r),
                          border: Border.all(color: theme.dividerColor),
                        ),
                        child: Text(
                          '${_currentSong.format.split(' ').first} • ${_currentSong.bitrate}',
                          style: AppTypography.labelSmall(textSecondary),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _openQueueSheet,
                      icon: Icon(
                        Icons.queue_music_rounded,
                        size: 20.sp,
                        color: theme.primaryColor,
                      ),
                      label: Text(
                        'Up Next Queue',
                        style: AppTypography.titleSmall(theme.primaryColor),
                      ),
                    ),
                  ],
                ),
              ),
              Gap(12.h),
            ],
          ),
        ),
      ),
    );
  }
}
