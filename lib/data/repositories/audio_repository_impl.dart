import 'dart:typed_data';
import 'package:fpdart/fpdart.dart';
import '../../core/enums/filter_type.dart';
import '../../core/native/audio_exceptions.dart';
import '../../core/native/audio_query_channel.dart';
import '../models/song_model.dart';
import 'audio_repository.dart';

class AudioRepositoryImpl implements AudioRepository {
  final AudioQueryChannel _channel;

  const AudioRepositoryImpl(this._channel);

  @override
  Future<AudioPermissionStatus> checkPermission() {
    return _channel.checkPermission();
  }

  @override
  Future<AudioPermissionStatus> requestPermission() {
    return _channel.requestPermission();
  }

  @override
  Future<void> openAppSettings() {
    return _channel.openAppSettings();
  }

  @override
  Future<Either<AudioStorageException, List<SongModel>>> fetchAudioFiles({
    int minDurationMs = 5000,
    SongFilterType filter = SongFilterType.all,
  }) async {
    try {
      final sortBy = _getSortBy(filter);
      final sortOrder = _getSortOrder(filter);

      final rawList = await _channel.queryAudioFiles(
        minDurationMs: minDurationMs,
        sortBy: sortBy,
        sortOrder: sortOrder,
      );

      final songs = rawList
          .map((map) => SongModel.fromMediaStoreMap(map))
          .toList();

      return Right(_applyFilter(songs, filter));
    } on AudioStorageException catch (e) {
      return Left(e);
    } catch (e) {
      return Left(
        AudioQueryException(
          message: 'An unexpected error occurred while scanning music files: $e',
        ),
      );
    }
  }

  @override
  Future<Uint8List?> getSongThumbnail(SongModel song, {int width = 300, int height = 300}) {
    final songId = int.tryParse(song.id) ?? 0;
    final albumId = song.albumId ?? 0;
    return _channel.getAudioThumbnail(
      songId: songId,
      albumId: albumId,
      width: width,
      height: height,
    );
  }

  @override
  Future<Either<AudioStorageException, SongModel>> renameSong({
    required SongModel song,
    required String newName,
  }) async {
    try {
      final songId = int.tryParse(song.id) ?? 0;
      final result = await _channel.renameAudio(
        songId: songId,
        path: song.path,
        newName: newName,
      );

      final updatedSong = song.copyWith(
        title: result.newTitle.isNotEmpty ? result.newTitle : song.title,
        displayName: result.newDisplayName.isNotEmpty
            ? result.newDisplayName
            : song.displayName,
        path: result.newPath.isNotEmpty ? result.newPath : song.path,
      );

      return Right(updatedSong);
    } on AudioStorageException catch (e) {
      return Left(e);
    } catch (e) {
      return Left(
        AudioRenameException(
          message: 'Could not rename track: $e',
        ),
      );
    }
  }

  @override
  Future<Either<AudioStorageException, bool>> deleteSong(SongModel song) async {
    try {
      final songId = int.tryParse(song.id) ?? 0;
      final success = await _channel.deleteAudio(
        songId: songId,
        path: song.path,
      );
      return Right(success);
    } on AudioStorageException catch (e) {
      return Left(e);
    } catch (e) {
      return Left(
        AudioDeleteException(
          message: 'Failed to delete audio file: $e',
        ),
      );
    }
  }

  String _getSortBy(SongFilterType filter) {
    switch (filter) {
      case SongFilterType.recentlyAdded:
        return 'DATE_ADDED';
      case SongFilterType.artist:
        return 'ARTIST';
      case SongFilterType.album:
        return 'ALBUM';
      case SongFilterType.duration:
        return 'DURATION';
      case SongFilterType.all:
        return 'TITLE';
    }
  }

  String _getSortOrder(SongFilterType filter) {
    switch (filter) {
      case SongFilterType.recentlyAdded:
      case SongFilterType.duration:
        return 'DESC';
      case SongFilterType.artist:
      case SongFilterType.album:
      case SongFilterType.all:
        return 'ASC';
    }
  }

  List<SongModel> _applyFilter(List<SongModel> songs, SongFilterType filter) {
    final list = List<SongModel>.from(songs);
    switch (filter) {
      case SongFilterType.all:
        list.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
        return list;
      case SongFilterType.recentlyAdded:
        list.sort((a, b) => (b.dateAdded ?? 0).compareTo(a.dateAdded ?? 0));
        return list;
      case SongFilterType.artist:
        list.sort((a, b) => a.artist.toLowerCase().compareTo(b.artist.toLowerCase()));
        return list;
      case SongFilterType.album:
        list.sort((a, b) => a.album.toLowerCase().compareTo(b.album.toLowerCase()));
        return list;
      case SongFilterType.duration:
        list.sort((a, b) => b.durationInSeconds.compareTo(a.durationInSeconds));
        return list;
    }
  }
}
