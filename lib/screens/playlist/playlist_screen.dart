import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';

import '../../config/routes/app_routes.dart';
import '../../config/theme/app_colors.dart';
import '../../config/theme/app_typography.dart';
import '../../core/widgets/delete_confirm_bottom_sheet.dart';
import '../../core/widgets/playlist_create_bottom_sheet.dart';
import '../../core/widgets/playlist_tile.dart';
import '../../core/widgets/shimmer_card.dart';
import '../../data/models/playlist_model.dart';
import '../../logic/playlist/playlist_cubit.dart';
import '../../logic/playlist/playlist_state.dart';

class PlaylistScreen extends StatefulWidget {
  const PlaylistScreen({super.key});

  @override
  State<PlaylistScreen> createState() => _PlaylistScreenState();
}

class _PlaylistScreenState extends State<PlaylistScreen> {
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      context.read<PlaylistCubit>().loadPlaylists();
    }
  }

  void _openCreateBottomSheet() {
    PlaylistCreateBottomSheet.show(
      context,
      onCreate: (name, colors) {
        context.read<PlaylistCubit>().createPlaylist(
              name,
              colors,
              initialSongs: const [],
            );
      },
    );
  }

  void _confirmDelete(PlaylistModel playlist) {
    DeleteConfirmBottomSheet.show(
      context,
      title: 'Delete Playlist',
      message:
          'Are you sure you want to delete "${playlist.name}"? This action cannot be undone.',
      confirmLabel: 'Delete',
      isPermanent: true,
      onConfirm: () {
        context.read<PlaylistCubit>().deletePlaylist(playlist.id);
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
            Text('Playlists', style: AppTypography.titleLarge(textPrimary)),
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
      body: BlocBuilder<PlaylistCubit, PlaylistState>(
        builder: (context, state) {
          if (state.status == PlaylistStatus.loading) {
            return ListView.builder(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              itemCount: 3,
              itemBuilder: (_, _) => const ShimmerCard.playlistTile(),
            );
          }

          final playlists = state.playlists;

          if (playlists.isEmpty) {
            return Center(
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
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              context.read<PlaylistCubit>().loadPlaylists();
            },
            child: ListView.builder(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              itemCount: playlists.length,
              itemBuilder: (context, index) {
                final playlist = playlists[index];
                return Padding(
                  padding: EdgeInsets.only(bottom: 8.h),
                  child: PlaylistTile(
                    playlist: playlist,
                    onTap: () => context.goToPlaylistSongs(playlist),
                    onDelete: () => _confirmDelete(playlist),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
