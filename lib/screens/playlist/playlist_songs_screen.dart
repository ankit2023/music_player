import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import '../../config/routes/app_routes.dart';
import '../../config/theme/app_colors.dart';
import '../../config/theme/app_typography.dart';
import '../../core/widgets/song_tile.dart';
import '../../data/models/playlist_model.dart';
import 'widgets/playlist_action_buttons.dart';
import 'widgets/playlist_header_banner.dart';

class PlaylistSongsScreen extends StatefulWidget {
  final PlaylistModel? playlist;

  const PlaylistSongsScreen({
    super.key,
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
    _playlist = widget.playlist ??
        const PlaylistModel(
          id: 'p_empty',
          name: 'Collection',
          description: 'Custom collection of audio tracks.',
          gradientColors: [Color(0xFF6366F1), Color(0xFFA855F7)],
          icon: Icons.album_rounded,
          songs: [],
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
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.popBack(),
        ),
        title: Text(
          _playlist.name,
          style: AppTypography.titleMedium(textPrimary),
        ),
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PlaylistHeaderBanner(playlist: _playlist),
                if (_playlist.songs.isNotEmpty)
                  PlaylistActionButtons(
                    onPlayAll: () {
                      if (_playlist.songs.isNotEmpty) {
                        context.goToSongDetails(_playlist.songs.first);
                      }
                    },
                    onShuffle: () {
                      if (_playlist.songs.isNotEmpty) {
                        context.goToSongDetails(_playlist.songs.last);
                      }
                    },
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
                child: Text(
                  'No tracks in this collection yet',
                  style: AppTypography.bodyMedium(textSecondary),
                ),
              ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final song = _playlist.songs[index];
                    return SongTile(
                      song: song,
                      onTap: () => context.goToSongDetails(song),
                      onFavoriteToggle: () {
                        setState(() {
                          final updatedSong = song.copyWith(
                            isFavorite: !song.isFavorite,
                          );
                          final updatedList = List.of(_playlist.songs);
                          updatedList[index] = updatedSong;
                          _playlist = _playlist.copyWith(songs: updatedList);
                        });
                      },
                    );
                  },
                  childCount: _playlist.songCount,
                ),
              ),
            ),
          SliverToBoxAdapter(
            child: Gap(30.h),
          ),
        ],
      ),
    );
  }
}
