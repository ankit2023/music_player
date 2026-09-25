import 'package:equatable/equatable.dart';
import '../../core/enums/filter_type.dart';
import '../../data/models/song_model.dart';
import '../../core/native/audio_query_channel.dart';

enum AudioLibraryStatus {
  initial,
  loading,
  permissionRequired,
  permissionPermanentlyDenied,
  loaded,
  error,
}

class AudioLibraryState extends Equatable {
  final AudioLibraryStatus status;
  final List<SongModel> songs;
  final List<SongModel> filteredSongs;
  final SongFilterType filter;
  final bool isAscending;
  final String searchQuery;
  final int minDurationSeconds;
  final List<String> availableFolders;
  final List<String> excludedFolders;
  final String? errorMessage;
  final String? userMessage;
  final PermissionDetails? permissionsStatus;

  const AudioLibraryState({
    this.status = AudioLibraryStatus.initial,
    this.songs = const [],
    this.filteredSongs = const [],
    this.filter = SongFilterType.all,
    this.isAscending = true,
    this.searchQuery = '',
    this.minDurationSeconds = 0,
    this.availableFolders = const [],
    this.excludedFolders = const [],
    this.errorMessage,
    this.userMessage,
    this.permissionsStatus,
  });

  bool get isLoading => status == AudioLibraryStatus.loading;
  bool get isPermissionRequired =>
      status == AudioLibraryStatus.permissionRequired ||
      status == AudioLibraryStatus.permissionPermanentlyDenied;
  bool get isPermanentlyDenied =>
      status == AudioLibraryStatus.permissionPermanentlyDenied;
  List<SongModel> get favorites => songs.where((s) => s.isFavorite).toList();

  AudioLibraryState copyWith({
    AudioLibraryStatus? status,
    List<SongModel>? songs,
    List<SongModel>? filteredSongs,
    SongFilterType? filter,
    bool? isAscending,
    String? searchQuery,
    int? minDurationSeconds,
    List<String>? availableFolders,
    List<String>? excludedFolders,
    String? errorMessage,
    bool clearError = false,
    String? userMessage,
    bool clearUserMessage = false,
    PermissionDetails? permissionsStatus,
  }) {
    return AudioLibraryState(
      status: status ?? this.status,
      songs: songs ?? this.songs,
      filteredSongs: filteredSongs ?? this.filteredSongs,
      filter: filter ?? this.filter,
      isAscending: isAscending ?? this.isAscending,
      searchQuery: searchQuery ?? this.searchQuery,
      minDurationSeconds: minDurationSeconds ?? this.minDurationSeconds,
      availableFolders: availableFolders ?? this.availableFolders,
      excludedFolders: excludedFolders ?? this.excludedFolders,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      userMessage:
          clearUserMessage ? null : (userMessage ?? this.userMessage),
      permissionsStatus: permissionsStatus ?? this.permissionsStatus,
    );
  }

  @override
  List<Object?> get props => [
        status,
        songs,
        filteredSongs,
        filter,
        isAscending,
        searchQuery,
        minDurationSeconds,
        availableFolders,
        excludedFolders,
        errorMessage,
        userMessage,
        permissionsStatus,
      ];
}
