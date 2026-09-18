import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import '../../config/routes/app_routes.dart';
import '../../config/theme/app_colors.dart';
import '../../config/theme/app_typography.dart';
import '../../core/enums/filter_type.dart';
import '../../core/widgets/filter_chips_bar.dart';
import '../../core/widgets/playlist_create_bottom_sheet.dart';
import '../../core/widgets/playlist_tile.dart';
import '../../core/widgets/shimmer_card.dart';
import '../../data/models/playlist_model.dart';
import '../../logic/audio/audio_library_cubit.dart';

class PlaylistScreen extends StatefulWidget {
  const PlaylistScreen({super.key});

  @override
  State<PlaylistScreen> createState() => _PlaylistScreenState();
}

class _PlaylistScreenState extends State<PlaylistScreen> {
  SongFilterType _selectedFilter = SongFilterType.all;
  final bool _isLoading = false;
  final List<PlaylistModel> _playlists = [];
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final songs = context.read<AudioLibraryCubit>().state.songs;
      if (songs.isNotEmpty) {
        _playlists.add(
          PlaylistModel(
            id: 'p_all',
            name: 'Device Library',
            description: 'All audio tracks scanned from device storage.',
            gradientColors: const [Color(0xFF6366F1), Color(0xFFA855F7)],
            icon: Icons.graphic_eq_rounded,
            songs: songs,
          ),
        );
      }
    }
  }

  void _openCreateBottomSheet() {
    PlaylistCreateBottomSheet.show(
      context,
      onCreate: (name, colors) {
        final songs = context.read<AudioLibraryCubit>().state.songs;
        setState(() {
          _playlists.insert(
            0,
            PlaylistModel(
              id: 'p_${DateTime.now().millisecondsSinceEpoch}',
              name: name,
              description: 'Custom playlist created by you.',
              gradientColors: colors,
              icon: Icons.album_rounded,
              songs: songs.take(10).toList(),
            ),
          );
        });
      },
    );
  }

  void _handleFilterChange(SongFilterType filter) {
    setState(() => _selectedFilter = filter);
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
        title: Row(
          children: [
            Container(
              padding: EdgeInsets.all(8.r),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    theme.primaryColor,
                    theme.primaryColor.withValues(alpha: 0.7),
                  ],
                ),
                borderRadius: BorderRadius.circular(10.r),
              ),
              child: Icon(
                Icons.queue_music_rounded,
                color: Colors.white,
                size: 20.sp,
              ),
            ),
            Gap(10.w),
            Text(
              'Playlists',
              style: AppTypography.titleLarge(textPrimary),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(
              Icons.add_circle_outline_rounded,
              color: theme.primaryColor,
              size: 26.sp,
            ),
            tooltip: 'New Playlist',
            onPressed: _openCreateBottomSheet,
          ),
          Gap(6.w),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Gap(4.h),
          FilterChipsBar(
            selectedFilter: _selectedFilter,
            onFilterSelected: _handleFilterChange,
          ),
          Gap(12.h),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.w),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Your Collections (${_playlists.length})',
                    style: AppTypography.labelLarge(textSecondary),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  'Tap to view songs',
                  style: AppTypography.labelSmall(theme.primaryColor),
                ),
              ],
            ),
          ),
          Gap(8.h),
          Expanded(
            child: _isLoading
                ? ListView.builder(
                    padding: EdgeInsets.symmetric(horizontal: 16.w),
                    itemCount: 3,
                    itemBuilder: (_, _) =>
                        const ShimmerCard.playlistTile(),
                  )
                : _playlists.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.playlist_add_rounded,
                              size: 64.sp,
                              color: textSecondary.withValues(alpha: 0.5),
                            ),
                            Gap(12.h),
                            Text(
                              'No playlists created yet',
                              style: AppTypography.titleMedium(textPrimary),
                            ),
                            Gap(6.h),
                            Text(
                              'Tap the + icon above to create your first playlist.',
                              style: AppTypography.bodySmall(textSecondary),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: EdgeInsets.symmetric(horizontal: 16.w),
                        itemCount: _playlists.length,
                        itemBuilder: (context, index) {
                          final playlist = _playlists[index];
                          return PlaylistTile(
                            playlist: playlist,
                            onTap: () => context.goToPlaylistSongs(playlist),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
