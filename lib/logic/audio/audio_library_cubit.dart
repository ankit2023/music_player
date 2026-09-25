import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/enums/filter_type.dart';
import '../../core/native/audio_query_channel.dart';
import '../../data/models/song_model.dart';
import '../../data/repositories/audio_repository.dart';
import '../../data/services/preference_service.dart';
import 'audio_library_state.dart';

class AudioLibraryCubit extends Cubit<AudioLibraryState> {
  final AudioRepository _audioRepository;
  final PreferenceService _preferenceService;

  AudioLibraryCubit(
    this._audioRepository,
    this._preferenceService,
  ) : super(const AudioLibraryState());

  /// Initialize and load songs from device storage
  Future<void> init() async {
    // Hydrate state immediately with cached saved songs for instant display
    final cachedFavorites = _preferenceService.getSavedSongsCache();
    if (cachedFavorites.isNotEmpty && state.songs.isEmpty) {
      emit(
        state.copyWith(
          songs: cachedFavorites,
          filteredSongs: cachedFavorites,
        ),
      );
    }
    await loadLibrary();
  }

  /// Check detailed status of audio and notification permissions
  Future<PermissionDetails> checkPermissionDetails() async {
    final details = await _audioRepository.checkPermissionDetails();
    emit(state.copyWith(permissionsStatus: details));
    return details;
  }

  /// Request audio permission and load songs
  Future<void> requestPermissionAndLoad() async {
    emit(state.copyWith(status: AudioLibraryStatus.loading, clearError: true));
    try {
      final permStatus = await _audioRepository.requestPermission();
      final details = await _audioRepository.checkPermissionDetails();
      emit(state.copyWith(permissionsStatus: details));

      if (permStatus == AudioPermissionStatus.granted) {
        await _fetchSongsInternal();
      } else if (permStatus == AudioPermissionStatus.permanentlyDenied) {
        emit(
          state.copyWith(
            status: AudioLibraryStatus.permissionPermanentlyDenied,
            errorMessage:
                'Audio storage permission is required. Please enable it in App Settings.',
          ),
        );
      } else {
        emit(
          state.copyWith(
            status: AudioLibraryStatus.permissionRequired,
            errorMessage: 'Audio storage permission was not granted.',
          ),
        );
      }
    } catch (e) {
      emit(
        state.copyWith(
          status: AudioLibraryStatus.error,
          errorMessage: 'Permission request failed: $e',
        ),
      );
    }
  }

  /// Load device library
  Future<void> loadLibrary({bool isRefresh = false}) async {
    if (!isRefresh && state.status == AudioLibraryStatus.loading) return;

    emit(state.copyWith(status: AudioLibraryStatus.loading, clearError: true));

    try {
      final permStatus = await _audioRepository.checkPermission();
      final details = await _audioRepository.checkPermissionDetails();
      emit(state.copyWith(permissionsStatus: details));

      if (permStatus != AudioPermissionStatus.granted) {
        emit(
          state.copyWith(
            status: permStatus == AudioPermissionStatus.permanentlyDenied
                ? AudioLibraryStatus.permissionPermanentlyDenied
                : AudioLibraryStatus.permissionRequired,
            errorMessage:
                'Please grant audio access to browse and play your music library.',
          ),
        );
        return;
      }

      await _fetchSongsInternal();
    } catch (e) {
      emit(
        state.copyWith(
          status: AudioLibraryStatus.error,
          errorMessage: 'Failed to access device library: $e',
        ),
      );
    }
  }

  Future<void> _fetchSongsInternal() async {
    final result = await _audioRepository.fetchAudioFiles(
      minDurationMs: state.minDurationSeconds * 1000,
      filter: state.filter,
    );

    result.fold(
      (failure) {
        emit(
          state.copyWith(
            status: AudioLibraryStatus.error,
            errorMessage: failure.message,
          ),
        );
      },
      (fetchedSongs) {
        final savedIds = _preferenceService.getSavedSongIds();
        final savedPaths = _preferenceService.getSavedSongPaths();

        // Restore saved / favorite status using persisted IDs and paths
        final mappedSongs = fetchedSongs.map((song) {
          final isSaved = savedIds.contains(song.id) ||
              (song.path.isNotEmpty && savedPaths.contains(song.path));
          return isSaved ? song.copyWith(isFavorite: true) : song;
        }).toList();

        // Update cached saved songs with latest metadata
        final currentFavorites =
            mappedSongs.where((s) => s.isFavorite).toList();
        _preferenceService.saveSavedSongsCache(currentFavorites);

        final filtered = _filterAndSearchList(
          mappedSongs,
          state.filter,
          state.searchQuery,
        );
        emit(
          state.copyWith(
            status: AudioLibraryStatus.loaded,
            songs: mappedSongs,
            filteredSongs: filtered,
            clearError: true,
          ),
        );
      },
    );
  }

  /// Open App Settings screen
  Future<void> openSettings() async {
    await _audioRepository.openAppSettings();
  }

  /// Change active category/sort filter
  void changeFilter(SongFilterType filter) {
    final filtered = _filterAndSearchList(state.songs, filter, state.searchQuery);
    emit(state.copyWith(filter: filter, filteredSongs: filtered));
  }

  /// Toggle sort order between ascending and descending
  void toggleSortOrder() {
    final newAscending = !state.isAscending;
    final filtered = _filterAndSearchList(
      state.songs,
      state.filter,
      state.searchQuery,
      isAscending: newAscending,
    );
    emit(state.copyWith(isAscending: newAscending, filteredSongs: filtered));
  }

  /// Search by title, artist, or album
  void search(String query) {
    final cleanQuery = query.trim();
    final filtered = _filterAndSearchList(state.songs, state.filter, cleanQuery);
    emit(state.copyWith(searchQuery: cleanQuery, filteredSongs: filtered));
  }

  /// Set minimum duration filter (in seconds)
  Future<void> setMinDuration(int seconds) async {
    emit(state.copyWith(minDurationSeconds: seconds));
    await loadLibrary(isRefresh: true);
  }

  /// Toggle favorite status and persist to SharedPreferences
  Future<void> toggleFavorite(SongModel song) async {
    final updatedSongs = state.songs.map((s) {
      if (s.id == song.id || (s.path.isNotEmpty && s.path == song.path)) {
        return s.copyWith(isFavorite: !s.isFavorite);
      }
      return s;
    }).toList();

    // If song was not present in current list, add it
    if (!state.songs.any(
        (s) => s.id == song.id || (s.path.isNotEmpty && s.path == song.path))) {
      final toggled = song.copyWith(isFavorite: !song.isFavorite);
      if (toggled.isFavorite) {
        updatedSongs.add(toggled);
      }
    }

    final updatedFiltered = _filterAndSearchList(
      updatedSongs,
      state.filter,
      state.searchQuery,
    );

    emit(state.copyWith(songs: updatedSongs, filteredSongs: updatedFiltered));

    // Persist saved IDs and file paths
    final currentFavorites = updatedSongs.where((s) => s.isFavorite).toList();
    final ids = currentFavorites.map((s) => s.id).toSet();
    final paths = currentFavorites
        .where((s) => s.path.isNotEmpty)
        .map((s) => s.path)
        .toSet();

    await _preferenceService.saveSavedSongIdsAndPaths(ids: ids, paths: paths);
    await _preferenceService.saveSavedSongsCache(currentFavorites);
  }

  /// Clear any transient toast / alert message
  void clearMessages() {
    emit(state.copyWith(clearError: true, clearUserMessage: true));
  }

  List<SongModel> _filterAndSearchList(
    List<SongModel> songs,
    SongFilterType filter,
    String query, {
    bool? isAscending,
  }) {
    var result = List<SongModel>.from(songs);

    // Filter by category
    switch (filter) {
      case SongFilterType.recentlyAdded:
        result.sort((a, b) => (b.dateAdded ?? 0).compareTo(a.dateAdded ?? 0));
        break;
      case SongFilterType.duration:
        result.sort((a, b) =>
            b.durationInSeconds.compareTo(a.durationInSeconds));
        break;
      case SongFilterType.artist:
        result.sort((a, b) =>
            a.artist.toLowerCase().compareTo(b.artist.toLowerCase()));
        break;
      case SongFilterType.album:
        result.sort((a, b) =>
            a.album.toLowerCase().compareTo(b.album.toLowerCase()));
        break;
      case SongFilterType.all:
        break;
    }

    // Sort direction
    final asc = isAscending ?? state.isAscending;
    if (!asc) {
      result = result.reversed.toList();
    }

    // Search query filtering
    if (query.isNotEmpty) {
      final q = query.toLowerCase();
      result = result.where((song) {
        return song.title.toLowerCase().contains(q) ||
            song.artist.toLowerCase().contains(q) ||
            song.album.toLowerCase().contains(q);
      }).toList();
    }

    return result;
  }
}
