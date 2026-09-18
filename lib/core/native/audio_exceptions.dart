import 'package:flutter/services.dart';

/// Base exception for all audio engine and storage operations.
sealed class AudioStorageException implements Exception {
  final String message;
  final String? code;
  final dynamic details;

  const AudioStorageException({
    required this.message,
    this.code,
    this.details,
  });

  @override
  String toString() => message;
}

/// Thrown when audio read or storage permissions are denied.
class StoragePermissionException extends AudioStorageException {
  final bool isPermanentlyDenied;

  const StoragePermissionException({
    required super.message,
    this.isPermanentlyDenied = false,
    super.code = 'ERR_PERMISSION_DENIED',
    super.details,
  });
}

/// Thrown when querying MediaStore files fails.
class AudioQueryException extends AudioStorageException {
  const AudioQueryException({
    required super.message,
    super.code = 'ERR_QUERY_FAILED',
    super.details,
  });
}

/// Thrown when a file does not exist on external or emulated storage.
class AudioFileNotFoundException extends AudioStorageException {
  final String path;

  const AudioFileNotFoundException({
    required this.path,
    required super.message,
    super.code = 'ERR_FILE_NOT_FOUND',
    super.details,
  });
}

/// Thrown when renaming an audio file fails (e.g. conflict, permission, invalid format).
class AudioRenameException extends AudioStorageException {
  const AudioRenameException({
    required super.message,
    super.code = 'ERR_RENAME_FAILED',
    super.details,
  });
}

/// Thrown when deleting an audio file fails.
class AudioDeleteException extends AudioStorageException {
  const AudioDeleteException({
    required super.message,
    super.code = 'ERR_DELETE_FAILED',
    super.details,
  });
}

/// Helper utility to format PlatformException into human-readable user messages.
class AudioExceptionHandler {
  static AudioStorageException fromPlatformException(PlatformException e) {
    switch (e.code) {
      case 'ERR_PERMISSION_DENIED':
        return StoragePermissionException(
          message:
              'Storage access denied. Please grant audio and storage permissions in your device settings to view your music library.',
          code: e.code,
          details: e.details,
        );
      case 'ERR_FILE_NOT_FOUND':
        return AudioFileNotFoundException(
          path: e.details?.toString() ?? '',
          message:
              e.message ?? 'The selected audio file was not found on your device storage.',
          code: e.code,
          details: e.details,
        );
      case 'ERR_FILE_EXISTS':
        return AudioRenameException(
          message:
              e.message ?? 'A file with this name already exists in this folder. Please choose a different name.',
          code: e.code,
          details: e.details,
        );
      case 'ERR_STORAGE_PERMISSION':
        return StoragePermissionException(
          message:
              'Permission denied by Android system. Storage write access is restricted on external storage.',
          code: e.code,
          details: e.details,
        );
      case 'ERR_DELETE_CANCELLED':
        return const AudioDeleteException(
          message: 'Audio deletion was cancelled.',
          code: 'ERR_DELETE_CANCELLED',
        );
      case 'ERR_DELETE_PERMISSION':
        return AudioDeleteException(
          message:
              e.message ?? 'Android system denied permission to delete this file.',
          code: e.code,
          details: e.details,
        );
      case 'ERR_INVALID_NAME':
        return AudioRenameException(
          message: e.message ?? 'The audio filename cannot be blank.',
          code: e.code,
          details: e.details,
        );
      case 'ERR_RENAME_FAILED':
        return AudioRenameException(
          message: e.message ?? 'Failed to rename the audio file.',
          code: e.code,
          details: e.details,
        );
      default:
        return AudioQueryException(
          message: e.message ?? 'An unexpected error occurred while accessing audio files.',
          code: e.code,
          details: e.details,
        );
    }
  }
}
