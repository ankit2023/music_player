import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';

import '../../config/routes/app_routes.dart';
import '../../config/theme/app_colors.dart';
import '../../config/theme/app_typography.dart';
import '../../core/widgets/delete_confirm_bottom_sheet.dart';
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
  List<SongModel> _getFilteredFavorites(List<SongModel> favorites) {
    final list = List<SongModel>.from(favorites);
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
          : RefreshIndicator(
              onRefresh: () async {},
              child: ListView.builder(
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
    );
  }
}
