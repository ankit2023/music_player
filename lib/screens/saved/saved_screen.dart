import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import '../../config/routes/app_routes.dart';
import '../../config/theme/app_colors.dart';
import '../../config/theme/app_typography.dart';
import '../../core/enums/filter_type.dart';
import '../../core/widgets/delete_confirm_bottom_sheet.dart';
import '../../core/widgets/filter_chips_bar.dart';
import '../../core/widgets/song_tile.dart';
import '../../data/models/song_model.dart';
import '../../logic/audio/audio_library_cubit.dart';
import 'widgets/saved_empty_state.dart';

class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key});

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  SongFilterType _selectedFilter = SongFilterType.all;

  void _handleFilterChange(SongFilterType filter) {
    setState(() => _selectedFilter = filter);
  }

  List<SongModel> _getFilteredFavorites(List<SongModel> favorites) {
    final list = List<SongModel>.from(favorites);
    switch (_selectedFilter) {
      case SongFilterType.all:
        break;
      case SongFilterType.recentlyAdded:
        list.sort((a, b) => (b.dateAdded ?? 0).compareTo(a.dateAdded ?? 0));
        break;
      case SongFilterType.artist:
        list.sort((a, b) => a.artist.compareTo(b.artist));
        break;
      case SongFilterType.album:
        list.sort((a, b) => a.album.compareTo(b.album));
        break;
      case SongFilterType.duration:
        list.sort((a, b) => b.durationInSeconds.compareTo(a.durationInSeconds));
        break;
    }
    return list;
  }

  void _removeFromFavorites(SongModel song) {
    DeleteConfirmBottomSheet.show(
      context,
      title: 'Remove Favorite',
      message: 'Remove "${song.title}" from your saved favorites?',
      confirmLabel: 'Remove',
      onConfirm: () {
        context.read<AudioLibraryCubit>().toggleFavorite(song);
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

    final allSongs = context.watch<AudioLibraryCubit>().state.songs;
    final favoriteSongs = allSongs.where((s) => s.isFavorite).toList();
    final displayedFavorites = _getFilteredFavorites(favoriteSongs);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: EdgeInsets.all(8.r),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10.r),
              ),
              child: Icon(
                Icons.favorite_rounded,
                color: AppColors.error,
                size: 20.sp,
              ),
            ),
            Gap(10.w),
            Text(
              'Saved Favorites',
              style: AppTypography.titleLarge(textPrimary),
            ),
          ],
        ),
      ),
      body: displayedFavorites.isEmpty
          ? const SavedEmptyState()
          : Column(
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
                          'Liked Songs (${displayedFavorites.length})',
                          style: AppTypography.labelLarge(textSecondary),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        'Sorted by ${_selectedFilter.label}',
                        style: AppTypography.labelSmall(theme.primaryColor),
                      ),
                    ],
                  ),
                ),
                Gap(8.h),
                Expanded(
                  child: ListView.builder(
                    padding: EdgeInsets.symmetric(horizontal: 16.w),
                    itemCount: displayedFavorites.length,
                    itemBuilder: (context, index) {
                      final song = displayedFavorites[index];
                      return SongTile(
                        song: song,
                        onTap: () => context.goToSongDetails(song),
                        onFavoriteToggle: () => _removeFromFavorites(song),
                        onDelete: () => _removeFromFavorites(song),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}
