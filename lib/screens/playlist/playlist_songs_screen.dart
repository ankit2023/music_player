import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';

import '../../config/routes/app_routes.dart';
import '../../config/theme/app_colors.dart';
import '../../config/theme/app_typography.dart';
import '../../core/ads/widgets/app_banner_ad.dart';
import '../../core/utils/di_injector.dart';
import '../../core/widgets/delete_confirm_bottom_sheet.dart';
import '../../core/widgets/song_tile.dart';
import '../../data/models/playlist_model.dart';
import '../../data/models/song_model.dart';
import '../../logic/audio/audio_library_cubit.dart';
import '../../logic/audio/audio_player_handler.dart';
import '../../logic/playlist/playlist_cubit.dart';
import '../../logic/playlist/playlist_state.dart';
import 'widgets/add_songs_to_playlist_bottom_sheet.dart';
import 'widgets/playlist_action_buttons.dart';
import 'widgets/playlist_header_banner.dart';

class PlaylistSongsScreen extends StatefulWidget {
  final String? playlistId;
  final String? name;
  final String? description;
  final Map<String, dynamic>? extraData;
  final PlaylistModel? playlist;

  const PlaylistSongsScreen({
    super.key,
    this.playlistId,
    this.name,
    this.description,
    this.extraData,
    this.playlist,
  });

  @override
  State<PlaylistSongsScreen> createState() => _PlaylistSongsScreenState();
}

class _PlaylistSongsScreenState extends State<PlaylistSongsScreen> {
  late PlaylistModel _playlist;

  @override
  void initState() {
    super.initState();
    _initPlaylist();
  }

  void _initPlaylist() {
    if (widget.playlist != null) {
      _playlist = widget.playlist!;
      return;
    }

    if (widget.extraData != null) {
      try {
        _playlist = PlaylistModel.fromJson(widget.extraData!);
        return;
      } catch (_) {}
    }

    final id = widget.playlistId ?? 'p_empty';
    final name = widget.name ?? 'Collection';
    final desc = widget.description ?? 'Custom collection of audio tracks.';

    _playlist = PlaylistModel(
      id: id,
      name: name,
      description: desc,
      gradientColors: const [Color(0xFF6366F1), Color(0xFFA855F7)],
      icon: Icons.album_rounded,
      songs: const [],
    );
  }

  void _confirmDelete() {
    DeleteConfirmBottomSheet.show(
      context,
      title: 'Delete Playlist',
      message:
          'Are you sure you want to delete "${_playlist.name}"? This action cannot be undone.',
      confirmLabel: 'Delete',
      isPermanent: true,
      onConfirm: () {
        context.read<PlaylistCubit>().deletePlaylist(_playlist.id);
        context.popBack();
      },
    );
  }

  void _openAddTracks() {
    AddSongsToPlaylistBottomSheet.show(context, playlist: _playlist);
  }

  void _removeSong(SongModel song) {
    context.read<PlaylistCubit>().removeSongFromPlaylist(_playlist.id, song.id);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Removed "${song.title}" from playlist'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textPrimary =
        theme.textTheme.bodyLarge?.color ?? AppColors.darkTextPrimary;
    final textSecondary =
        theme.textTheme.bodyMedium?.color ?? AppColors.darkTextSecondary;
    final audioHandler = sl<AudioPlayerHandler>();

    return BlocBuilder<PlaylistCubit, PlaylistState>(
      builder: (context, playlistState) {
        final match = playlistState.playlists
            .where((p) => p.id == _playlist.id)
            .firstOrNull;
        if (match != null) {
          _playlist = match;
        }

        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded),
              onPressed: () => context.popBack(),
            ),
            title: Text(
              _playlist.name,
              style: AppTypography.titleMedium(textPrimary),
            ),
            actions: [
              IconButton(
                onPressed: _openAddTracks,
                icon: const Icon(Icons.playlist_add_rounded),
                tooltip: 'Add Tracks to Playlist',
              ),
              Gap(6.w),
            ],
          ),
          body: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PlaylistHeaderBanner(playlist: _playlist),
                    PlaylistActionButtons(
                      onPlayAll: () {
                        if (_playlist.songs.isNotEmpty) {
                          audioHandler.playPlaylist(
                            _playlist,
                            initialIndex: 0,
                            shuffle: false,
                          );
                          context.goToSongDetails(_playlist.songs.first);
                        }
                      },
                      onShuffle: () {
                        if (_playlist.songs.isNotEmpty) {
                          audioHandler.playPlaylist(
                            _playlist,
                            initialIndex: 0,
                            shuffle: true,
                          );
                          final firstShuffled =
                              audioHandler.currentSong ?? _playlist.songs.first;
                          context.goToSongDetails(firstShuffled);
                        }
                      },
                      onAddSongs: _openAddTracks,
                      onDelete: _confirmDelete,
                    ),
                    Gap(8.h),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20.w),
                      child: Text(
                        'Tracks (${_playlist.songCount})',
                        style: AppTypography.labelLarge(textSecondary),
                      ),
                    ),
                    Gap(8.h),
                  ],
                ),
              ),
              if (_playlist.songs.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(28.r),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 64.r,
                            height: 64.r,
                            decoration: BoxDecoration(
                              color: theme.primaryColor.withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.queue_music_rounded,
                              size: 32.sp,
                              color: theme.primaryColor,
                            ),
                          ),
                          Gap(16.h),
                          Text(
                            'This playlist is empty',
                            style: AppTypography.titleMedium(textPrimary),
                          ),
                          Gap(6.h),
                          Text(
                            'Add your favorite tracks to start listening.',
                            style: AppTypography.bodySmall(textSecondary),
                            textAlign: TextAlign.center,
                          ),
                          Gap(18.h),
                          ElevatedButton.icon(
                            onPressed: _openAddTracks,
                            icon: const Icon(Icons.add_rounded),
                            label: const Text('Add Tracks Now'),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                StreamBuilder<SongModel?>(
                  stream: audioHandler.currentSongStream,
                  initialData: audioHandler.currentSong,
                  builder: (context, songSnapshot) {
                    final currentPlayingId = songSnapshot.data?.id;

                    return SliverPadding(
                      padding: EdgeInsets.symmetric(horizontal: 16.w),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate((context, index) {
                          final song = _playlist.songs[index];
                          return SongTile(
                            song: song,
                            isPlaying: currentPlayingId == song.id,
                            onTap: () {
                              audioHandler.playPlaylist(
                                _playlist,
                                initialIndex: index,
                                shuffle: false,
                              );
                              context.goToSongDetails(song);
                            },
                            onFavoriteToggle: () {
                              context.read<AudioLibraryCubit>().toggleFavorite(
                                song,
                              );
                              setState(() {
                                final updatedSong = song.copyWith(
                                  isFavorite: !song.isFavorite,
                                );
                                final updatedList = List.of(_playlist.songs);
                                updatedList[index] = updatedSong;
                                _playlist = _playlist.copyWith(
                                  songs: updatedList,
                                );
                              });
                            },
                            onRemove: () => _removeSong(song),
                          );
                        }, childCount: _playlist.songCount),
                      ),
                    );
                  },
                ),
              SliverToBoxAdapter(child: Gap(30.h)),
            ],
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            child: AppBannerAd.baseLayout(
              key: ValueKey('playlist_songs_banner_${_playlist.id}'),
            ),
          ),
        );
      },
    );
  }
}
