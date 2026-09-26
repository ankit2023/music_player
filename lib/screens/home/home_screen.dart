import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';

import '../../config/routes/app_routes.dart';
import '../../config/theme/app_colors.dart';
import '../../config/theme/app_typography.dart';
import '../../core/enums/filter_type.dart';
import '../../core/services/ad_service.dart';
import '../../core/utils/di_injector.dart';
import '../../core/widgets/shimmer_card.dart';
import '../../core/widgets/song_tile.dart';
import '../../data/models/song_model.dart';
import '../../logic/audio/audio_library_cubit.dart';
import '../../logic/audio/audio_library_state.dart';
import '../../logic/audio/audio_player_handler.dart';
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

  @override
  void initState() {
    super.initState();
    final cubit = context.read<AudioLibraryCubit>();
    if (cubit.state.status == AudioLibraryStatus.initial) {
      cubit.loadLibrary();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      sl<AdService>().showAppOpenAd();
    });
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
        context.read<AudioLibraryCubit>().search('');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textSecondary =
        theme.textTheme.bodyMedium?.color ?? AppColors.darkTextSecondary;
    final textPrimary =
        theme.textTheme.bodyLarge?.color ?? AppColors.darkTextPrimary;

    return BlocConsumer<AudioLibraryCubit, AudioLibraryState>(
      listener: (context, state) {
        if (state.errorMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.errorMessage!),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
              action: state.isPermanentlyDenied
                  ? SnackBarAction(
                      label: 'Settings',
                      textColor: Colors.white,
                      onPressed: () =>
                          context.read<AudioLibraryCubit>().openSettings(),
                    )
                  : null,
            ),
          );
          context.read<AudioLibraryCubit>().clearMessages();
        }

        if (state.userMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.userMessage!),
              backgroundColor: theme.primaryColor,
              behavior: SnackBarBehavior.floating,
            ),
          );
          context.read<AudioLibraryCubit>().clearMessages();
        }
      },
      builder: (context, state) {
        final cubit = context.read<AudioLibraryCubit>();
        final songs = state.filteredSongs;

        return Scaffold(
          appBar: HomeAppBar(
            isSearchActive: _isSearchActive,
            isLoading: state.isLoading,
            onSearchToggle: _toggleSearch,
            onRefreshLibrary: () => cubit.loadLibrary(isRefresh: true),
          ),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_isSearchActive) ...[
                HomeSearchBar(
                  controller: _searchController,
                  onChanged: (query) => cubit.search(query),
                  onClear: () {
                    _searchController.clear();
                    cubit.search('');
                  },
                ),
                Gap(8.h),
              ],
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Gap(20.w),
                  Expanded(
                    child: Text(
                      'All Tracks (${songs.length})',
                      style: AppTypography.labelLarge(textSecondary),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        onPressed: () => cubit.toggleSortOrder(),
                        icon: Transform.flip(
                          flipY: !state.isAscending,
                          child: Icon(
                            Icons.sort,
                            size: 18.sp,
                            color: textPrimary,
                          ),
                        ),
                        tooltip: state.isAscending ? 'Ascending' : 'Descending',
                        visualDensity: VisualDensity.compact,
                      ),

                      PopupMenuButton<SongFilterType>(
                        initialValue: state.filter,
                        tooltip: 'Sort by',
                        menuPadding: EdgeInsets.zero,
                        onSelected: (filter) => cubit.changeFilter(filter),
                        itemBuilder: (context) {
                          return SongFilterType.values.map((filter) {
                            final isSelected = filter == state.filter;
                            return PopupMenuItem<SongFilterType>(
                              value: filter,
                              height: 40.h,
                              child: Row(
                                children: [
                                  Text(
                                    filter.label,
                                    style:
                                        AppTypography.bodyMedium(
                                          isSelected
                                              ? theme.primaryColor
                                              : textPrimary,
                                        ).copyWith(
                                          fontWeight: isSelected
                                              ? FontWeight.w600
                                              : FontWeight.normal,
                                        ),
                                  ),
                                  Gap(12.w),
                                  if (isSelected)
                                    Icon(
                                      Icons.check_rounded,
                                      size: 18.sp,
                                      color: theme.primaryColor,
                                    ),
                                ],
                              ),
                            );
                          }).toList();
                        },
                        child: Icon(Icons.tune, size: 18.sp),
                      ),

                      Gap(20.w),
                    ],
                  ),
                ],
              ),

              Expanded(
                child: Builder(
                  builder: (context) {
                    // Permission Banner
                    if (state.isPermissionRequired) {
                      return _buildPermissionRequiredView(
                        context,
                        theme,
                        textPrimary,
                        textSecondary,
                        isPermanentlyDenied: state.isPermanentlyDenied,
                      );
                    }

                    // Loading Shimmer
                    if (state.isLoading) {
                      return ListView.builder(
                        padding: EdgeInsets.symmetric(horizontal: 16.w),
                        itemCount: 8,
                        itemBuilder: (_, _) => const ShimmerCard.songTile(),
                      );
                    }

                    // Empty View
                    if (songs.isEmpty) {
                      return _buildEmptyView(
                        theme,
                        textPrimary,
                        textSecondary,
                        isSearching: state.searchQuery.isNotEmpty,
                      );
                    }

                    // Songs List with Pull-to-refresh
                    return RefreshIndicator(
                      onRefresh: () => cubit.loadLibrary(isRefresh: true),
                      color: theme.primaryColor,
                      child: StreamBuilder<SongModel?>(
                        stream: sl<AudioPlayerHandler>().currentSongStream,
                        initialData: sl<AudioPlayerHandler>().currentSong,
                        builder: (context, songSnap) {
                          final currentId = songSnap.data?.id;

                          return ListView.builder(
                            itemCount: songs.length,
                            itemBuilder: (context, index) {
                              final song = songs[index];
                              return SongTile(
                                song: song,
                                isPlaying: currentId == song.id,
                                onTap: () {
                                  sl<AudioPlayerHandler>().playSong(
                                    song,
                                    queue: songs,
                                  );
                                  context.goToSongDetails(song);
                                },
                                onFavoriteToggle: () =>
                                    cubit.toggleFavorite(song),
                              );
                            },
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPermissionRequiredView(
    BuildContext context,
    ThemeData theme,
    Color textPrimary,
    Color textSecondary, {
    required bool isPermanentlyDenied,
  }) {
    final cubit = context.read<AudioLibraryCubit>();

    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 32.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.all(20.r),
              decoration: BoxDecoration(
                color: theme.primaryColor.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.folder_shared_rounded,
                size: 56.sp,
                color: theme.primaryColor,
              ),
            ),
            Gap(20.h),
            Text(
              'Permission Required',
              style: AppTypography.titleLarge(textPrimary),
              textAlign: TextAlign.center,
            ),
            Gap(8.h),
            Text(
              isPermanentlyDenied
                  ? 'Access to audio files has been permanently denied. Please grant permission in your system settings to browse local music.'
                  : 'SoundWave needs permission to read audio files and metadata from your device storage.',
              style: AppTypography.bodyMedium(textSecondary),
              textAlign: TextAlign.center,
            ),
            Gap(24.h),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: Icon(
                  isPermanentlyDenied
                      ? Icons.settings_rounded
                      : Icons.lock_open_rounded,
                  size: 20.sp,
                ),
                label: Text(
                  isPermanentlyDenied
                      ? 'Open App Settings'
                      : 'Grant Permission',
                ),
                onPressed: () {
                  if (isPermanentlyDenied) {
                    cubit.openSettings();
                  } else {
                    cubit.requestPermissionAndLoad();
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyView(
    ThemeData theme,
    Color textPrimary,
    Color textSecondary, {
    required bool isSearching,
  }) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 32.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isSearching ? Icons.search_off_rounded : Icons.music_off_outlined,
              size: 64.sp,
              color: textSecondary.withValues(alpha: 0.6),
            ),
            Gap(16.h),
            Text(
              isSearching
                  ? 'No songs match your search'
                  : 'No audio files found',
              style: AppTypography.titleMedium(textPrimary),
            ),
            Gap(6.h),
            Text(
              isSearching
                  ? 'Try searching by a different track title, artist, or album.'
                  : 'No audio tracks found on internal or external storage (>= 5s duration).',
              style: AppTypography.bodySmall(textSecondary),
              textAlign: TextAlign.center,
            ),
            if (!isSearching) ...[
              Gap(20.h),
              OutlinedButton.icon(
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Rescan Storage'),
                onPressed: () => context.read<AudioLibraryCubit>().loadLibrary(
                  isRefresh: true,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
