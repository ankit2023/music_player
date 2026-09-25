import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';

import '../../../config/theme/app_colors.dart';
import '../../../config/theme/app_typography.dart';
import '../../../core/widgets/song_artwork_widget.dart';
import '../../../data/models/playlist_model.dart';
import '../../../logic/audio/audio_library_cubit.dart';
import '../../../logic/playlist/playlist_cubit.dart';

class AddSongsToPlaylistBottomSheet extends StatefulWidget {
  final PlaylistModel playlist;

  const AddSongsToPlaylistBottomSheet({
    super.key,
    required this.playlist,
  });

  static Future<void> show(
    BuildContext context, {
    required PlaylistModel playlist,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (_) => AddSongsToPlaylistBottomSheet(playlist: playlist),
    );
  }

  @override
  State<AddSongsToPlaylistBottomSheet> createState() =>
      _AddSongsToPlaylistBottomSheetState();
}

class _AddSongsToPlaylistBottomSheetState
    extends State<AddSongsToPlaylistBottomSheet> {
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _selectedSongIds = {};
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textPrimary =
        theme.textTheme.bodyLarge?.color ?? AppColors.darkTextPrimary;
    final textSecondary =
        theme.textTheme.bodyMedium?.color ?? AppColors.darkTextSecondary;

    final librarySongs = context.read<AudioLibraryCubit>().state.songs;
    final existingIds = widget.playlist.songs.map((s) => s.id).toSet();
    final existingPaths = widget.playlist.songs
        .where((s) => s.path.isNotEmpty)
        .map((s) => s.path)
        .toSet();

    final filteredSongs = librarySongs.where((song) {
      if (_searchQuery.isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return song.title.toLowerCase().contains(q) ||
          song.artist.toLowerCase().contains(q) ||
          song.album.toLowerCase().contains(q);
    }).toList();

    return Container(
      height: MediaQuery.of(context).size.height * 0.78,
      padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 14.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 44.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: theme.dividerColor,
                borderRadius: BorderRadius.circular(2.r),
              ),
            ),
          ),
          Gap(16.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Add Tracks',
                style: AppTypography.titleLarge(textPrimary),
              ),
              Text(
                widget.playlist.name,
                style: AppTypography.labelLarge(theme.primaryColor),
              ),
            ],
          ),
          Gap(12.h),
          TextField(
            controller: _searchController,
            onChanged: (val) {
              setState(() {
                _searchQuery = val.trim();
              });
            },
            style: AppTypography.bodyMedium(textPrimary),
            decoration: InputDecoration(
              hintText: 'Search songs, artists...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    )
                  : null,
            ),
          ),
          Gap(12.h),
          Expanded(
            child: filteredSongs.isEmpty
                ? Center(
                    child: Text(
                      'No tracks match your search',
                      style: AppTypography.bodyMedium(textSecondary),
                    ),
                  )
                : ListView.builder(
                    itemCount: filteredSongs.length,
                    itemBuilder: (context, index) {
                      final song = filteredSongs[index];
                      final isAlreadyInPlaylist = existingIds.contains(song.id) ||
                          (song.path.isNotEmpty && existingPaths.contains(song.path));
                      final isSelected = _selectedSongIds.contains(song.id);

                      return ListTile(
                        contentPadding: EdgeInsets.symmetric(vertical: 2.h),
                        leading: SongArtworkWidget(
                          song: song,
                          size: 44.r,
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        title: Text(
                          song.title,
                          style: AppTypography.titleSmall(
                            isAlreadyInPlaylist ? textSecondary : textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          '${song.artist} • ${song.duration}',
                          style: AppTypography.bodySmall(textSecondary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: isAlreadyInPlaylist
                            ? Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 8.w,
                                  vertical: 4.h,
                                ),
                                decoration: BoxDecoration(
                                  color: theme.dividerColor.withValues(alpha: 0.3),
                                  borderRadius: BorderRadius.circular(6.r),
                                ),
                                child: Text(
                                  'Added',
                                  style: AppTypography.labelSmall(textSecondary),
                                ),
                              )
                            : Checkbox(
                                value: isSelected,
                                activeColor: theme.primaryColor,
                                onChanged: (checked) {
                                  setState(() {
                                    if (checked == true) {
                                      _selectedSongIds.add(song.id);
                                    } else {
                                      _selectedSongIds.remove(song.id);
                                    }
                                  });
                                },
                              ),
                        onTap: isAlreadyInPlaylist
                            ? null
                            : () {
                                setState(() {
                                  if (isSelected) {
                                    _selectedSongIds.remove(song.id);
                                  } else {
                                    _selectedSongIds.add(song.id);
                                  }
                                });
                              },
                      );
                    },
                  ),
          ),
          Gap(12.h),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _selectedSongIds.isEmpty
                  ? null
                  : () async {
                      final selectedSongs = librarySongs
                          .where((s) => _selectedSongIds.contains(s.id))
                          .toList();
                      final cubit = context.read<PlaylistCubit>();
                      await cubit.addSongsToPlaylist(
                        widget.playlist.id,
                        selectedSongs,
                      );
                      if (context.mounted) {
                        Navigator.of(context).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Added ${selectedSongs.length} track(s) to "${widget.playlist.name}"',
                            ),
                            behavior: SnackBarBehavior.floating,
                            backgroundColor: AppColors.success,
                          ),
                        );
                      }
                    },
              icon: const Icon(Icons.playlist_add_rounded),
              label: Text(
                _selectedSongIds.isEmpty
                    ? 'Select tracks to add'
                    : 'Add ${_selectedSongIds.length} Track${_selectedSongIds.length > 1 ? 's' : ''}',
              ),
            ),
          ),
          Gap(8.h),
        ],
      ),
    );
  }
}
