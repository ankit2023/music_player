import 'dart:typed_data';
import 'package:fpdart/fpdart.dart';
import '../../core/enums/filter_type.dart';
import '../../core/native/audio_exceptions.dart';
import '../../core/native/audio_query_channel.dart';
import '../models/song_model.dart';

abstract class AudioRepository {
  /// Check current audio & storage permission status
  Future<AudioPermissionStatus> checkPermission();

  /// Request audio & storage permission
  Future<AudioPermissionStatus> requestPermission();

  /// Open Android App Settings
  Future<void> openAppSettings();

  /// Fetch all audio tracks from device storage using native MediaStore ContentResolver
  Future<Either<AudioStorageException, List<SongModel>>> fetchAudioFiles({
    int minDurationMs = 5000,
    SongFilterType filter = SongFilterType.all,
  });

  /// Retrieve high-res or thumbnail artwork bytes for a given song
  Future<Uint8List?> getSongThumbnail(SongModel song, {int width = 300, int height = 300});

  /// Rename an audio file directly on external storage (e.g. emulated/0 or SD card)
  Future<Either<AudioStorageException, SongModel>> renameSong({
    required SongModel song,
    required String newName,
  });

  /// Delete an audio file directly from external storage and MediaStore
  Future<Either<AudioStorageException, bool>> deleteSong(SongModel song);
}
