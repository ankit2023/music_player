import 'package:flutter/services.dart';
import 'audio_exceptions.dart';

enum AudioPermissionStatus {
  granted,
  denied,
  permanentlyDenied,
}

class PermissionDetails {
  final bool audioGranted;
  final bool notificationsGranted;

  const PermissionDetails({
    required this.audioGranted,
    required this.notificationsGranted,
  });

  factory PermissionDetails.fromMap(Map<dynamic, dynamic> map) {
    return PermissionDetails(
      audioGranted: map['audio'] as bool? ?? false,
      notificationsGranted: map['notifications'] as bool? ?? false,
    );
  }
}

class AudioQueryChannel {
  static const MethodChannel _channel =
      MethodChannel('com.music_player.audio/query');

  const AudioQueryChannel();

  /// Check whether runtime audio permission is granted.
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

  /// Request runtime audio & notification permission from the user.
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

  /// Check detailed status of audio and notification permissions.
  Future<PermissionDetails> checkPermissionDetails() async {
    try {
      final result =
          await _channel.invokeMapMethod<dynamic, dynamic>('checkPermissionDetails');
      if (result == null) {
        final isGranted = (await checkPermission()) == AudioPermissionStatus.granted;
        return PermissionDetails(
          audioGranted: isGranted,
          notificationsGranted: true,
        );
      }
      return PermissionDetails.fromMap(result);
    } catch (_) {
      final isGranted = (await checkPermission()) == AudioPermissionStatus.granted;
      return PermissionDetails(
        audioGranted: isGranted,
        notificationsGranted: true,
      );
    }
  }

  /// Optionally request notification permission.
  Future<void> requestNotificationPermission() async {
    try {
      await _channel.invokeMethod('requestNotificationPermission');
    } catch (_) {}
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
    int minDurationMs = 0,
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
    String path = '',
    int width = 300,
    int height = 300,
  }) async {
    try {
      final result = await _channel.invokeMethod<Uint8List>(
        'getAudioThumbnail',
        {
          'songId': songId,
          'albumId': albumId,
          'path': path,
          'width': width,
          'height': height,
        },
      );
      return result;
    } catch (_) {
      return null;
    }
  }
  /// Get initial audio URI if app was launched via an external intent (e.g. from File Explorer)
  Future<String?> getInitialAudioUri() async {
    try {
      final uri = await _channel.invokeMethod<String>('getInitialAudioUri');
      return uri;
    } catch (_) {
      return null;
    }
  }

  /// Resolve audio file metadata from an external URI (content:// or file://)
  Future<Map<String, dynamic>?> resolveAudioUri(String uri) async {
    try {
      final result = await _channel.invokeMapMethod<String, dynamic>(
        'resolveAudioUri',
        {'uri': uri},
      );
      return result;
    } catch (_) {
      return null;
    }
  }

  /// Set listener for incoming audio file intents while app is active or in background
  void setIncomingAudioListener(void Function(String uri) onUri) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onAudioFileOpened') {
        final uri = call.arguments as String?;
        if (uri != null && uri.isNotEmpty) {
          onUri(uri);
        }
      }
    });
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
