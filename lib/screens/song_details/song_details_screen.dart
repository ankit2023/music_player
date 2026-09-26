import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../config/routes/app_routes.dart';
import '../../config/theme/app_colors.dart';
import '../../config/theme/app_typography.dart';
import '../../core/utils/di_injector.dart';
import '../../core/widgets/banner_ad_widget.dart';
import '../../core/widgets/select_playlist_bottom_sheet.dart';
import '../../core/widgets/song_details_bottom_sheet.dart';
import '../../data/models/song_model.dart';
import '../../logic/audio/audio_library_cubit.dart';
import '../../logic/audio/audio_player_handler.dart';
import 'widgets/song_album_art_view.dart';
import 'widgets/song_player_controls.dart';
import 'widgets/song_progress_bar.dart';
import 'widgets/song_queue_sheet.dart';

class SongDetailsScreen extends StatefulWidget {
  final String? songId;
  final String? title;
  final String? artist;
  final String? album;
  final String? duration;
  final int? durationInSeconds;
  final String? path;
  final String? contentUri;
  final String? albumArtUri;
  final String? size;
  final String? bitrate;
  final String? format;
  final SongModel? song;

  const SongDetailsScreen({
    super.key,
    this.songId,
    this.title,
    this.artist,
    this.album,
    this.duration,
    this.durationInSeconds,
    this.path,
    this.contentUri,
    this.albumArtUri,
    this.size,
    this.bitrate,
    this.format,
    this.song,
  });

  @override
  State<SongDetailsScreen> createState() => _SongDetailsScreenState();
}

class _SongDetailsScreenState extends State<SongDetailsScreen> {
  late final AudioPlayerHandler _audioHandler;
  StreamSubscription? _songSub;
  StreamSubscription? _posSub;
  SongModel? _currentSong;
  double _currentPosition = 0.0;
  double _totalDuration = 180.0;

  @override
  void initState() {
    super.initState();
    _audioHandler = sl<AudioPlayerHandler>();

    SongModel? targetSong;
    if (widget.song != null) {
      targetSong = widget.song;
    } else if (widget.songId != null && widget.songId!.isNotEmpty) {
      targetSong = SongModel(
        id: widget.songId!,
        title: widget.title?.isNotEmpty == true
            ? widget.title!
            : 'Unknown Track',
        artist: widget.artist?.isNotEmpty == true
            ? widget.artist!
            : 'Unknown Artist',
        album: widget.album?.isNotEmpty == true
            ? widget.album!
            : 'Device Storage',
        duration: widget.duration?.isNotEmpty == true
            ? widget.duration!
            : '00:00',
        durationInSeconds: widget.durationInSeconds ?? 0,
        path: widget.path ?? '',
        contentUri: widget.contentUri,
        albumArtUri: widget.albumArtUri,
        size: widget.size ?? '0 MB',
        bitrate: widget.bitrate ?? '320 kbps',
        format: widget.format ?? 'MP3 Audio',
        gradientColors: const [Color(0xFF6366F1), Color(0xFFA855F7)],
      );
    } else {
      targetSong = _audioHandler.currentSong;
    }

    if (targetSong != null) {
      _currentSong = targetSong;
      _totalDuration = targetSong.durationInSeconds > 0
          ? targetSong.durationInSeconds.toDouble()
          : 180.0;

      if (_audioHandler.currentSong?.id != targetSong.id) {
        final songs = context.read<AudioLibraryCubit>().state.filteredSongs;
        _audioHandler.playSong(
          targetSong,
          queue: songs.isNotEmpty ? songs : [targetSong],
        );
      }
    } else {
      _currentSong = const SongModel(
        id: '0',
        title: 'Unknown Track',
        artist: 'Unknown Artist',
        album: 'Device Storage',
        duration: '00:00',
        durationInSeconds: 0,
        gradientColors: [Color(0xFF6366F1), Color(0xFFA855F7)],
      );
    }

    _songSub = _audioHandler.currentSongStream.listen((song) {
      if (song != null && mounted) {
        setState(() {
          _currentSong = song;
          if (song.durationInSeconds > 0) {
            _totalDuration = song.durationInSeconds.toDouble();
          }
        });
      }
    });

    _posSub = _audioHandler.player.positionStream.listen((pos) {
      if (mounted) {
        setState(() {
          _currentPosition = pos.inMilliseconds / 1000.0;
        });
      }
    });

    _audioHandler.player.durationStream.listen((dur) {
      if (dur != null && dur.inSeconds > 0 && mounted) {
        setState(() {
          _totalDuration = dur.inMilliseconds / 1000.0;
        });
      }
    });
  }

  @override
  void dispose() {
    _songSub?.cancel();
    _posSub?.cancel();
    super.dispose();
  }

  void _openQueueSheet() {
    final queue = _audioHandler.currentQueue.isNotEmpty
        ? _audioHandler.currentQueue
        : context.read<AudioLibraryCubit>().state.filteredSongs;

    final activeSong =
        _currentSong ??
        (queue.isNotEmpty
            ? queue.first
            : const SongModel(
                id: '0',
                title: 'Queue',
                artist: 'Music Player',
                album: '',
                duration: '00:00',
                durationInSeconds: 0,
                gradientColors: [Color(0xFF6366F1), Color(0xFFA855F7)],
              ));

    SongQueueSheet.show(
      context,
      songs: queue,
      currentSong: activeSong,
      onSongSelected: (selectedSong) {
        _audioHandler.playSong(selectedSong);
      },
    );
  }

  void _showInfoSheet() {
    if (_currentSong != null) {
      SongDetailsBottomSheet.show(context, song: _currentSong!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textPrimary =
        theme.textTheme.bodyLarge?.color ?? AppColors.darkTextPrimary;
    final textSecondary =
        theme.textTheme.bodyMedium?.color ?? AppColors.darkTextSecondary;
    final song = _currentSong;

    if (song == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return StreamBuilder<PlaybackState>(
      stream: _audioHandler.playbackState,
      initialData: _audioHandler.playbackState.value,
      builder: (context, playbackSnapshot) {
        final playback = playbackSnapshot.data;
        final isPlaying = playback?.playing ?? false;
        final isShuffle = _audioHandler.isShuffleEnabled;
        final repeatMode = _audioHandler.currentRepeatMode;

        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 30),
              onPressed: () => context.popBack(),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PLAYING FROM STORAGE',
                  style: AppTypography.labelSmall(
                    textSecondary,
                  ).copyWith(letterSpacing: 1.2, fontWeight: FontWeight.w600),
                ),
                Text(
                  song.album,
                  style: AppTypography.labelMedium(textPrimary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.playlist_add_rounded),
                tooltip: 'Add to Playlist',
                onPressed: () =>
                    SelectPlaylistBottomSheet.show(context, song: song),
              ),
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
              padding: EdgeInsets.symmetric(vertical: 8.h),
              child: Column(
                children: [
                  Gap(12.h),
                  SongAlbumArtView(song: song, isPlaying: isPlaying),
                  Gap(24.h),

                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 24.w),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                song.title,
                                style: AppTypography.displaySmall(textPrimary),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Gap(6.h),
                              Text(
                                song.artist,
                                style: AppTypography.bodyLarge(textSecondary),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            song.isFavorite
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            color: song.isFavorite
                                ? AppColors.error
                                : textSecondary,
                            size: 28.sp,
                          ),
                          onPressed: () {
                            context.read<AudioLibraryCubit>().toggleFavorite(
                              song,
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  Gap(16.h),
                  BannerAdWidget(adSize: AdSize.largeBanner),
                  Gap(16.h),
                  SongProgressBar(
                    currentPosition: _currentPosition,
                    totalDuration: _totalDuration > 0 ? _totalDuration : 180.0,
                    onSeek: (val) {
                      _audioHandler.seek(
                        Duration(milliseconds: (val * 1000).toInt()),
                      );
                    },
                  ),
                  Gap(16.h),
                  SongPlayerControls(
                    isPlaying: isPlaying,
                    isShuffle: isShuffle,
                    repeatMode: repeatMode,
                    onPlayPause: () => _audioHandler.togglePlayPause(),
                    onPrevious: () => _audioHandler.skipToPrevious(),
                    onNext: () => _audioHandler.skipToNext(),
                    onToggleShuffle: () => _audioHandler.toggleShuffle(),
                    onToggleRepeat: () => _audioHandler.toggleRepeat(),
                  ),
                  Gap(20.h),

                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 24.w,
                      vertical: 8.h,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 10.w,
                              vertical: 4.h,
                            ),
                            decoration: BoxDecoration(
                              color: theme.cardColor,
                              borderRadius: BorderRadius.circular(8.r),
                              border: Border.all(color: theme.dividerColor),
                            ),
                            child: Text(
                              '${song.format.split(' ').first} • ${song.bitrate}',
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
      },
    );
  }
}
