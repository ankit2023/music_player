import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import '../../config/routes/app_routes.dart';
import '../../config/theme/app_colors.dart';
import '../../config/theme/app_typography.dart';
import '../../core/enums/filter_type.dart';
import '../../core/widgets/delete_confirm_bottom_sheet.dart';
import '../../core/widgets/filter_chips_bar.dart';
import '../../core/widgets/shimmer_card.dart';
import '../../core/widgets/song_tile.dart';
import '../../data/models/song_model.dart';
import '../../logic/mock/mock_data.dart';
import 'widgets/home_app_bar.dart';
import 'widgets/home_search_bar.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _isSearchActive = false;
  bool _isLoading = false;
  SongFilterType _selectedFilter = SongFilterType.all;
  late List<SongModel> _songs;

  @override
  void initState() {
    super.initState();
    _songs = List.from(MockData.songs);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    setState(() {
      _isSearchActive = !_isSearchActive;
      if (!_isSearchActive) {
        _searchController.clear();
      }
    });
  }

  void _toggleLoading() {
    setState(() => _isLoading = !_isLoading);
  }

  void _handleFilterChange(SongFilterType filter) {
    setState(() {
      _selectedFilter = filter;
      _applyFilter();
    });
  }

  void _applyFilter() {
    List<SongModel> list = List.from(MockData.songs);
    switch (_selectedFilter) {
      case SongFilterType.all:
        break;
      case SongFilterType.recentlyAdded:
        list = list.reversed.toList();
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
    _songs = list;
  }

  void _toggleFavorite(int index) {
    setState(() {
      _songs[index] = _songs[index].copyWith(
        isFavorite: !_songs[index].isFavorite,
      );
    });
  }

  void _confirmDeleteSong(SongModel song, int index) {
    DeleteConfirmBottomSheet.show(
      context,
      title: 'Remove Song',
      message: 'Are you sure you want to remove "${song.title}" from your library?',
      confirmLabel: 'Remove',
      onConfirm: () {
        setState(() {
          _songs.removeAt(index);
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textSecondary =
        theme.textTheme.bodyMedium?.color ?? AppColors.darkTextSecondary;

    final filteredSongs = _songs.where((song) {
      final query = _searchController.text.trim().toLowerCase();
      if (query.isEmpty) return true;
      return song.title.toLowerCase().contains(query) ||
          song.artist.toLowerCase().contains(query) ||
          song.album.toLowerCase().contains(query);
    }).toList();

    return Scaffold(
      appBar: HomeAppBar(
        isSearchActive: _isSearchActive,
        isLoading: _isLoading,
        onSearchToggle: _toggleSearch,
        onToggleLoading: _toggleLoading,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_isSearchActive)
            HomeSearchBar(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              onClear: () => setState(() => _searchController.clear()),
            ),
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
                    'All Tracks (${filteredSongs.length})',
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
            child: _isLoading
                ? ListView.builder(
                    padding: EdgeInsets.symmetric(horizontal: 16.w),
                    itemCount: 8,
                    itemBuilder: (_, _) => const ShimmerCard.songTile(),
                  )
                : filteredSongs.isEmpty
                    ? Center(
                        child: Text(
                          'No songs match your search',
                          style: AppTypography.bodyMedium(textSecondary),
                        ),
                      )
                    : ListView.builder(
                        padding: EdgeInsets.symmetric(horizontal: 16.w),
                        itemCount: filteredSongs.length,
                        itemBuilder: (context, index) {
                          final song = filteredSongs[index];
                          return SongTile(
                            song: song,
                            onTap: () => context.goToSongDetails(song),
                            onFavoriteToggle: () => _toggleFavorite(index),
                            onDelete: () => _confirmDeleteSong(song, index),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
