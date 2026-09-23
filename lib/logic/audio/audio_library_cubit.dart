import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/enums/filter_type.dart';
import '../../core/native/audio_query_channel.dart';
import '../../data/models/song_model.dart';
import '../../data/repositories/audio_repository.dart';
import 'audio_library_state.dart';

class AudioLibraryCubit extends Cubit<AudioLibraryState> {
  final AudioRepository _audioRepository;

  AudioLibraryCubit(this._audioRepository) : super(const AudioLibraryState());

  /// Initialize and load songs from device storage
  Future<void> init() async {
    await loadLibrary();
  }

  /// Request permissions and load songs
  Future<void> requestPermissionAndLoad() async {
    emit(state.copyWith(status: AudioLibraryStatus.loading, clearError: true));
    try {
      final permStatus = await _audioRepository.requestPermission();
      if (permStatus == AudioPermissionStatus.granted) {
        await _fetchSongsInternal();
      } else if (permStatus == AudioPermissionStatus.permanentlyDenied) {
        emit(
          state.copyWith(
            status: AudioLibraryStatus.permissionPermanentlyDenied,
            errorMessage:
                'Storage permission is required to browse your audio tracks. Please enable it in App Settings.',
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
      if (permStatus != AudioPermissionStatus.granted) {
        // Try requesting automatically
        final reqStatus = await _audioRepository.requestPermission();
        if (reqStatus != AudioPermissionStatus.granted) {
          emit(
            state.copyWith(
              status: reqStatus == AudioPermissionStatus.permanentlyDenied
                  ? AudioLibraryStatus.permissionPermanentlyDenied
                  : AudioLibraryStatus.permissionRequired,
              errorMessage:
                  'Please allow access to audio files to display your music library.',
            ),
          );
          return;
        }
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
        final filtered = _filterAndSearchList(
          fetchedSongs,
          state.filter,
          state.searchQuery,
        );
        emit(
          state.copyWith(
            status: AudioLibraryStatus.loaded,
            songs: fetchedSongs,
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

  /// Rename an audio track and its underlying physical storage file
  Future<bool> renameSong(SongModel song, String newTitle) async {
    final result = await _audioRepository.renameSong(
      song: song,
      newName: newTitle,
    );

    return result.fold(
      (failure) {
        emit(state.copyWith(errorMessage: failure.message));
        return false;
      },
      (updatedSong) {
        final updatedSongs = state.songs.map((s) {
          return s.id == song.id ? updatedSong : s;
        }).toList();

        final updatedFiltered = _filterAndSearchList(
          updatedSongs,
          state.filter,
          state.searchQuery,
        );

        emit(
          state.copyWith(
            songs: updatedSongs,
            filteredSongs: updatedFiltered,
            userMessage: 'Track successfully renamed to "${updatedSong.title}".',
            clearError: true,
          ),
        );
        return true;
      },
    );
  }

  /// Delete an audio track directly from storage and MediaStore
  Future<bool> deleteSong(SongModel song) async {
    final result = await _audioRepository.deleteSong(song);

    return result.fold(
      (failure) {
        emit(state.copyWith(errorMessage: failure.message));
        return false;
      },
      (success) {
        if (!success) {
          emit(state.copyWith(errorMessage: 'Unable to remove "${song.title}".'));
          return false;
        }

        final updatedSongs =
            state.songs.where((s) => s.id != song.id).toList();
        final updatedFiltered = _filterAndSearchList(
          updatedSongs,
          state.filter,
          state.searchQuery,
        );

        emit(
          state.copyWith(
            songs: updatedSongs,
            filteredSongs: updatedFiltered,
            userMessage: '"${song.title}" was removed from your device storage.',
            clearError: true,
          ),
        );
        return true;
      },
    );
  }

  /// Toggle favorite status
  void toggleFavorite(SongModel song) {
    final updatedSongs = state.songs.map((s) {
      if (s.id == song.id) {
        return s.copyWith(isFavorite: !s.isFavorite);
      }
      return s;
    }).toList();

    final updatedFiltered = _filterAndSearchList(
      updatedSongs,
      state.filter,
      state.searchQuery,
    );

    emit(state.copyWith(songs: updatedSongs, filteredSongs: updatedFiltered));
  }

  /// Clear any transient toast / alert message
  void clearMessages() {
    emit(state.copyWith(clearError: true, clearUserMessage: true));
  }

  List<SongModel> _filterAndSearchList(
    List<SongModel> list,
    SongFilterType filter,
    String query, {
    bool? isAscending,
  }) {
    final ascending = isAscending ?? state.isAscending;
    var result = List<SongModel>.from(list);

    // Apply query
    if (query.isNotEmpty) {
      final q = query.toLowerCase();
      result = result.where((s) {
        return s.title.toLowerCase().contains(q) ||
            s.artist.toLowerCase().contains(q) ||
            s.album.toLowerCase().contains(q);
      }).toList();
    }

    // Apply sorting/filter
    switch (filter) {
      case SongFilterType.all:
        result.sort((a, b) {
          final cmp = a.title.toLowerCase().compareTo(b.title.toLowerCase());
          return ascending ? cmp : -cmp;
        });
        break;
      case SongFilterType.recentlyAdded:
        result.sort((a, b) {
          final cmp = (b.dateAdded ?? 0).compareTo(a.dateAdded ?? 0);
          return ascending ? cmp : -cmp;
        });
        break;
      case SongFilterType.artist:
        result.sort((a, b) {
          final cmp = a.artist.toLowerCase().compareTo(b.artist.toLowerCase());
          return ascending ? cmp : -cmp;
        });
        break;
      case SongFilterType.album:
        result.sort((a, b) {
          final cmp = a.album.toLowerCase().compareTo(b.album.toLowerCase());
          return ascending ? cmp : -cmp;
        });
        break;
      case SongFilterType.duration:
        result.sort((a, b) {
          final cmp = b.durationInSeconds.compareTo(a.durationInSeconds);
          return ascending ? cmp : -cmp;
        });
        break;
    }

    return result;
  }
}
