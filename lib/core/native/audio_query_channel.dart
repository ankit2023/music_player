import 'package:flutter/services.dart';
import 'audio_exceptions.dart';

enum AudioPermissionStatus {
  granted,
  denied,
  permanentlyDenied,
}

class RenameAudioResult {
  final bool success;
  final String newTitle;
  final String newDisplayName;
  final String newPath;
  final bool physicalRenamed;

  const RenameAudioResult({
    required this.success,
    required this.newTitle,
    required this.newDisplayName,
    required this.newPath,
    required this.physicalRenamed,
  });

  factory RenameAudioResult.fromMap(Map<dynamic, dynamic> map) {
    return RenameAudioResult(
      success: map['success'] as bool? ?? false,
      newTitle: map['newTitle'] as String? ?? '',
      newDisplayName: map['newDisplayName'] as String? ?? '',
      newPath: map['newPath'] as String? ?? '',
      physicalRenamed: map['physicalRenamed'] as bool? ?? false,
    );
  }
}

class AudioQueryChannel {
  static const MethodChannel _channel =
      MethodChannel('com.music_player.audio/query');

  const AudioQueryChannel();

  /// Check whether runtime audio/storage permission is granted.
  Future<AudioPermissionStatus> checkPermission() async {
    try {
      final result = await _channel.invokeMethod<String>('checkPermission');
      return _parsePermissionStatus(result);
    } on PlatformException catch (e) {
      throw AudioExceptionHandler.fromPlatformException(e);
    } catch (e) {
      throw AudioQueryException(message: 'Failed to check permissions: $e');
    }
  }

  /// Request runtime audio/storage permission from the user.
  Future<AudioPermissionStatus> requestPermission() async {
    try {
      final result = await _channel.invokeMethod<String>('requestPermission');
      return _parsePermissionStatus(result);
    } on PlatformException catch (e) {
      throw AudioExceptionHandler.fromPlatformException(e);
    } catch (e) {
      throw AudioQueryException(message: 'Failed to request permissions: $e');
    }
  }

  /// Open Android App Info settings screen (used if permanently denied).
  Future<void> openAppSettings() async {
    try {
      await _channel.invokeMethod('openAppSettings');
    } on PlatformException catch (e) {
      throw AudioExceptionHandler.fromPlatformException(e);
    }
  }

  /// Fetch audio files via native Android MediaStore ContentResolver.
  Future<List<Map<String, dynamic>>> queryAudioFiles({
    int minDurationMs = 5000,
    String sortBy = 'DATE_ADDED',
    String sortOrder = 'DESC',
  }) async {
    try {
      final result = await _channel.invokeListMethod<dynamic>(
        'queryAudioFiles',
        {
          'minDurationMs': minDurationMs,
          'sortBy': sortBy,
          'sortOrder': sortOrder,
        },
      );

      if (result == null) return [];

      return result.map((item) {
        if (item is Map) {
          return Map<String, dynamic>.from(item);
        }
        return <String, dynamic>{};
      }).toList();
    } on PlatformException catch (e) {
      throw AudioExceptionHandler.fromPlatformException(e);
    } catch (e) {
      throw AudioQueryException(message: 'Failed to retrieve audio files: $e');
    }
  }

  /// Get compressed thumbnail bytes directly from ContentResolver or MediaStore.
  Future<Uint8List?> getAudioThumbnail({
    required int songId,
    required int albumId,
    int width = 300,
    int height = 300,
  }) async {
    try {
      final result = await _channel.invokeMethod<Uint8List>(
        'getAudioThumbnail',
        {
          'songId': songId,
          'albumId': albumId,
          'width': width,
          'height': height,
        },
      );
      return result;
    } catch (_) {
      // Thumbnail retrieval failures should not break the app; fallback gracefully
      return null;
    }
  }

  /// Rename an audio file directly on external storage and update MediaStore.
  Future<RenameAudioResult> renameAudio({
    required int songId,
    required String path,
    required String newName,
  }) async {
    try {
      final result = await _channel.invokeMapMethod<dynamic, dynamic>(
        'renameAudio',
        {
          'songId': songId,
          'path': path,
          'newName': newName,
        },
      );

      if (result == null) {
        throw const AudioRenameException(
          message: 'Unknown error occurred while renaming the file.',
        );
      }

      return RenameAudioResult.fromMap(result);
    } on PlatformException catch (e) {
      throw AudioExceptionHandler.fromPlatformException(e);
    } catch (e) {
      throw AudioRenameException(
        message: 'Could not complete rename operation: $e',
      );
    }
  }

  /// Delete an audio file directly from external storage and MediaStore.
  Future<bool> deleteAudio({
    required int songId,
    required String path,
  }) async {
    try {
      final result = await _channel.invokeMapMethod<dynamic, dynamic>(
        'deleteAudio',
        {
          'songId': songId,
          'path': path,
        },
      );

      return (result?['success'] as bool?) ?? false;
    } on PlatformException catch (e) {
      throw AudioExceptionHandler.fromPlatformException(e);
    } catch (e) {
      throw AudioDeleteException(
        message: 'Could not delete audio file: $e',
      );
    }
  }

  AudioPermissionStatus _parsePermissionStatus(String? status) {
    switch (status) {
      case 'granted':
        return AudioPermissionStatus.granted;
      case 'permanently_denied':
        return AudioPermissionStatus.permanentlyDenied;
      case 'denied':
      default:
        return AudioPermissionStatus.denied;
    }
  }
}
