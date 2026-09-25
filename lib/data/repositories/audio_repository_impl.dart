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
  Future<PermissionDetails> checkPermissionDetails() {
    return _channel.checkPermissionDetails();
  }

  @override
  Future<void> requestNotificationPermission() {
    return _channel.requestNotificationPermission();
  }

  @override
  Future<void> openAppSettings() {
    return _channel.openAppSettings();
  }

  @override
  Future<Either<AudioStorageException, List<SongModel>>> fetchAudioFiles({
    int minDurationMs = 0,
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
      path: song.path,
      width: width,
      height: height,
    );
  }

  @override
  Future<String?> getInitialAudioUri() {
    return _channel.getInitialAudioUri();
  }

  @override
  Future<SongModel?> resolveExternalAudioUri(String uri) async {
    final map = await _channel.resolveAudioUri(uri);
    if (map == null || map.isEmpty) return null;
    try {
      return SongModel.fromMediaStoreMap(map);
    } catch (_) {
      return null;
    }
  }

  @override
  void setIncomingAudioListener(void Function(String uri) onUri) {
    _channel.setIncomingAudioListener(onUri);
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
        return 'DATE_ADDED';
    }
  }

  String _getSortOrder(SongFilterType filter) {
    switch (filter) {
      case SongFilterType.recentlyAdded:
      case SongFilterType.duration:
      case SongFilterType.all:
        return 'DESC';
      case SongFilterType.artist:
      case SongFilterType.album:
        return 'ASC';
    }
  }

  List<SongModel> _applyFilter(List<SongModel> songs, SongFilterType filter) {
    switch (filter) {
      case SongFilterType.recentlyAdded:
        return songs;
      case SongFilterType.duration:
        final list = List<SongModel>.from(songs);
        list.sort((a, b) => b.durationInSeconds.compareTo(a.durationInSeconds));
        return list;
      case SongFilterType.artist:
        final list = List<SongModel>.from(songs);
        list.sort((a, b) => a.artist.toLowerCase().compareTo(b.artist.toLowerCase()));
        return list;
      case SongFilterType.album:
        final list = List<SongModel>.from(songs);
        list.sort((a, b) => a.album.toLowerCase().compareTo(b.album.toLowerCase()));
        return list;
      case SongFilterType.all:
        return songs;
    }
  }
}
