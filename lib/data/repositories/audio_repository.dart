import 'dart:typed_data';
import 'package:fpdart/fpdart.dart';
import '../../core/enums/filter_type.dart';
import '../../core/native/audio_exceptions.dart';
import '../../core/native/audio_query_channel.dart';
import '../models/song_model.dart';

abstract class AudioRepository {
  /// Check current audio permission status
  Future<AudioPermissionStatus> checkPermission();

  /// Request audio permission (and notification permission on Android 13+)
  Future<AudioPermissionStatus> requestPermission();

  /// Check detailed status of audio and notification permissions
  Future<PermissionDetails> checkPermissionDetails();

  /// Request notification permission optionally
  Future<void> requestNotificationPermission();

  /// Open Android App Settings
  Future<void> openAppSettings();

  /// Fetch all audio tracks from device storage using native MediaStore ContentResolver
  Future<Either<AudioStorageException, List<SongModel>>> fetchAudioFiles({
    int minDurationMs = 0,
    SongFilterType filter = SongFilterType.all,
  });

  /// Retrieve high-res or thumbnail artwork bytes for a given song
  Future<Uint8List?> getSongThumbnail(SongModel song, {int width = 300, int height = 300});

  /// Get initial audio URI if launched via an external intent (e.g. from File Explorer)
  Future<String?> getInitialAudioUri();

  /// Resolve audio file metadata from an external URI
  Future<SongModel?> resolveExternalAudioUri(String uri);

  /// Set listener for incoming audio file intents while app is active
  void setIncomingAudioListener(void Function(String uri) onUri);
}
