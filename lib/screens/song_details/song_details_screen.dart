import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import '../../config/routes/app_routes.dart';
import '../../config/theme/app_colors.dart';
import '../../config/theme/app_typography.dart';
import '../../core/widgets/song_details_bottom_sheet.dart';
import '../../data/models/song_model.dart';
import '../../logic/mock/mock_data.dart';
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
  double _currentPosition = 84.0; // 01:24

  @override
  void initState() {
    super.initState();
    _currentSong = widget.song ?? MockData.songs.first;
  }

  void _onNext() {
    final currentIndex =
        MockData.songs.indexWhere((s) => s.id == _currentSong.id);
    final nextIndex = (currentIndex + 1) % MockData.songs.length;
    setState(() {
      _currentSong = MockData.songs[nextIndex];
      _currentPosition = 0;
    });
  }

  void _onPrevious() {
    final currentIndex =
        MockData.songs.indexWhere((s) => s.id == _currentSong.id);
    final prevIndex =
        currentIndex <= 0 ? MockData.songs.length - 1 : currentIndex - 1;
    setState(() {
      _currentSong = MockData.songs[prevIndex];
      _currentPosition = 0;
    });
  }

  void _openQueueSheet() {
    SongQueueSheet.show(
      context,
      songs: MockData.songs,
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
              'PLAYING FROM LIBRARY',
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
            tooltip: 'Audio Info',
            onPressed: () =>
                SongDetailsBottomSheet.show(context, _currentSong),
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
                totalDuration: _currentSong.durationInSeconds.toDouble(),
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
