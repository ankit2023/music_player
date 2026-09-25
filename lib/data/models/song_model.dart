import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

class SongModel extends Equatable {
  final String id;
  final String title;
  final String displayName;
  final String artist;
  final String album;
  final int? albumId;
  final String duration;
  final int durationInSeconds;
  final List<Color> gradientColors;
  final bool isFavorite;
  final String bitrate;
  final String size;
  final int sizeInBytes;
  final String format;
  final String path;
  final String? contentUri;
  final String? albumArtUri;
  final String? mimeType;
  final int? dateAdded;

  const SongModel({
    required this.id,
    required this.title,
    this.displayName = '',
    required this.artist,
    required this.album,
    this.albumId,
    required this.duration,
    required this.durationInSeconds,
    required this.gradientColors,
    this.isFavorite = false,
    this.bitrate = '320 kbps',
    this.size = '8.4 MB',
    this.sizeInBytes = 0,
    this.format = 'MP3 Audio',
    this.path = '/storage/emulated/0/Music/',
    this.contentUri,
    this.albumArtUri,
    this.mimeType,
    this.dateAdded,
  });

  /// Palette presets for audio cards to create vibrant UI gradients
  static const List<List<Color>> _gradientPalettes = [
    [Color(0xFF6366F1), Color(0xFFA855F7)], // Indigo to Purple
    [Color(0xFFEC4899), Color(0xFFF43F5E)], // Pink to Rose
    [Color(0xFF06B6D4), Color(0xFF3B82F6)], // Cyan to Blue
    [Color(0xFF10B981), Color(0xFF059669)], // Emerald
    [Color(0xFFF59E0B), Color(0xFFEA580C)], // Amber to Orange
    [Color(0xFF8B5CF6), Color(0xFFD946EF)], // Violet to Fuchsia
    [Color(0xFF14B8A6), Color(0xFF0284C7)], // Teal to Sky
    [Color(0xFFF43F5E), Color(0xFFFB923C)], // Rose to Peach
  ];

  factory SongModel.fromMediaStoreMap(Map<String, dynamic> map) {
    final id = map['id']?.toString() ?? '0';
    final rawTitle = (map['title'] as String?)?.trim();
    final displayName = (map['displayName'] as String?)?.trim() ?? '';
    final path = (map['path'] as String?) ?? '';

    // If title is missing or generic, fall back to file name without extension
    final String title;
    if (rawTitle != null &&
        rawTitle.isNotEmpty &&
        rawTitle != '<unknown>' &&
        rawTitle != 'Unknown Track' &&
        rawTitle != 'Unknown Title') {
      title = rawTitle;
    } else if (displayName.isNotEmpty) {
      title = displayName.contains('.')
          ? displayName.substring(0, displayName.lastIndexOf('.'))
          : displayName;
    } else if (path.isNotEmpty) {
      final fileName = path.split('/').last;
      title = fileName.contains('.')
          ? fileName.substring(0, fileName.lastIndexOf('.'))
          : (fileName.isNotEmpty ? fileName : 'Audio Track');
    } else {
      title = 'Audio Track';
    }

    final finalDisplayName = displayName.isNotEmpty
        ? displayName
        : (path.isNotEmpty ? path.split('/').last : '$title.mp3');

    final rawArtist = (map['artist'] as String?)?.trim();
    final artist = (rawArtist != null && rawArtist.isNotEmpty && rawArtist != '<unknown>')
        ? rawArtist
        : 'Unknown Artist';

    final rawAlbum = (map['album'] as String?)?.trim();
    final album = (rawAlbum != null && rawAlbum.isNotEmpty && rawAlbum != '<unknown>')
        ? rawAlbum
        : 'Unknown Album';

    final albumId = (map['albumId'] as num?)?.toInt();
    final durationMs = (map['durationMs'] as num?)?.toInt() ?? 0;
    final durationInSec = (durationMs / 1000).round();
    final sizeBytes = (map['sizeBytes'] as num?)?.toInt() ?? 0;
    final mimeType = (map['mimeType'] as String?) ?? 'audio/mpeg';
    final contentUri = map['contentUri'] as String?;
    final albumArtUri = map['albumArtUri'] as String?;
    final dateAdded = (map['dateAdded'] as num?)?.toInt();

    // Deterministic gradient selection based on song id/title
    final hash = (id.hashCode ^ title.hashCode).abs();
    final palette = _gradientPalettes[hash % _gradientPalettes.length];

    // Format duration e.g. 03:45
    final minutes = (durationInSec ~/ 60).toString().padLeft(2, '0');
    final seconds = (durationInSec % 60).toString().padLeft(2, '0');
    final formattedDuration = '$minutes:$seconds';

    // Format file size e.g. 5.2 MB
    final formattedSize = _formatFileSize(sizeBytes);

    // Human-friendly format label
    final formattedFormat = _formatAudioType(path, mimeType);

    // Approximate bitrate from size and duration
    final bitrate = _estimateBitrate(sizeBytes, durationInSec);

    return SongModel(
      id: id,
      title: title,
      displayName: finalDisplayName,
      artist: artist,
      album: album,
      albumId: albumId,
      duration: formattedDuration,
      durationInSeconds: durationInSec,
      gradientColors: palette,
      size: formattedSize,
      sizeInBytes: sizeBytes,
      format: formattedFormat,
      bitrate: bitrate,
      path: path,
      contentUri: contentUri,
      albumArtUri: albumArtUri,
      mimeType: mimeType,
      dateAdded: dateAdded,
    );
  }

  static String _formatFileSize(int bytes) {
    if (bytes <= 0) return '0 KB';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  static String _formatAudioType(String path, String mimeType) {
    final lowerPath = path.toLowerCase();
    final lowerMime = mimeType.toLowerCase();
    if (lowerPath.endsWith('.mp3') || lowerMime.contains('mpeg') || lowerMime.contains('mp3')) {
      return 'MP3 Audio';
    }
    if (lowerPath.endsWith('.wav') || lowerMime.contains('wav')) return 'WAV Audio';
    if (lowerPath.endsWith('.flac') || lowerMime.contains('flac')) return 'FLAC Lossless';
    if (lowerPath.endsWith('.m4a') || lowerMime.contains('mp4') || lowerMime.contains('m4a')) {
      return 'M4A Audio';
    }
    if (lowerPath.endsWith('.aac') || lowerMime.contains('aac')) return 'AAC Audio';
    if (lowerPath.endsWith('.ogg') || lowerMime.contains('ogg')) return 'OGG Vorbis';
    if (lowerPath.endsWith('.opus') || lowerMime.contains('opus')) return 'Opus Audio';
    if (lowerPath.endsWith('.wma') || lowerMime.contains('wma')) return 'WMA Audio';
    if (lowerPath.endsWith('.amr') || lowerMime.contains('amr')) return 'AMR Audio';
    if (lowerPath.endsWith('.mid') || lowerPath.endsWith('.midi') || lowerMime.contains('midi')) {
      return 'MIDI Audio';
    }
    return 'Audio Track';
  }

  static String _estimateBitrate(int bytes, int seconds) {
    if (bytes <= 0 || seconds <= 0) return '320 kbps';
    final bits = bytes * 8;
    final kbps = (bits / seconds / 1000).round();
    // Clamp to realistic audio bitrates
    final clamped = kbps.clamp(64, 1411);
    return '$clamped kbps';
  }

  SongModel copyWith({
    String? id,
    String? title,
    String? displayName,
    String? artist,
    String? album,
    int? albumId,
    String? duration,
    int? durationInSeconds,
    List<Color>? gradientColors,
    bool? isFavorite,
    String? bitrate,
    String? size,
    int? sizeInBytes,
    String? format,
    String? path,
    String? contentUri,
    String? albumArtUri,
    String? mimeType,
    int? dateAdded,
  }) {
    return SongModel(
      id: id ?? this.id,
      title: title ?? this.title,
      displayName: displayName ?? this.displayName,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      albumId: albumId ?? this.albumId,
      duration: duration ?? this.duration,
      durationInSeconds: durationInSeconds ?? this.durationInSeconds,
      gradientColors: gradientColors ?? this.gradientColors,
      isFavorite: isFavorite ?? this.isFavorite,
      bitrate: bitrate ?? this.bitrate,
      size: size ?? this.size,
      sizeInBytes: sizeInBytes ?? this.sizeInBytes,
      format: format ?? this.format,
      path: path ?? this.path,
      contentUri: contentUri ?? this.contentUri,
      albumArtUri: albumArtUri ?? this.albumArtUri,
      mimeType: mimeType ?? this.mimeType,
      dateAdded: dateAdded ?? this.dateAdded,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'displayName': displayName,
      'artist': artist,
      'album': album,
      'albumId': albumId,
      'duration': duration,
      'durationInSeconds': durationInSeconds,
      'gradientColors': gradientColors.map((c) => c.toARGB32()).toList(),
      'isFavorite': isFavorite,
      'bitrate': bitrate,
      'size': size,
      'sizeInBytes': sizeInBytes,
      'format': format,
      'path': path,
      'contentUri': contentUri,
      'albumArtUri': albumArtUri,
      'mimeType': mimeType,
      'dateAdded': dateAdded,
    };
  }

  factory SongModel.fromJson(Map<String, dynamic> json) {
    final colorList = (json['gradientColors'] as List<dynamic>?)
        ?.map((c) => Color((c as num).toInt()))
        .toList();

    return SongModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Unknown Title',
      displayName: json['displayName']?.toString() ?? '',
      artist: json['artist']?.toString() ?? 'Unknown Artist',
      album: json['album']?.toString() ?? 'Unknown Album',
      albumId: (json['albumId'] as num?)?.toInt(),
      duration: json['duration']?.toString() ?? '00:00',
      durationInSeconds: (json['durationInSeconds'] as num?)?.toInt() ?? 0,
      gradientColors: (colorList != null && colorList.isNotEmpty)
          ? colorList
          : const [Color(0xFF6366F1), Color(0xFFA855F7)],
      isFavorite: json['isFavorite'] == true,
      bitrate: json['bitrate']?.toString() ?? '320 kbps',
      size: json['size']?.toString() ?? '0 MB',
      sizeInBytes: (json['sizeInBytes'] as num?)?.toInt() ?? 0,
      format: json['format']?.toString() ?? 'MP3 Audio',
      path: json['path']?.toString() ?? '',
      contentUri: json['contentUri']?.toString(),
      albumArtUri: json['albumArtUri']?.toString(),
      mimeType: json['mimeType']?.toString(),
      dateAdded: (json['dateAdded'] as num?)?.toInt(),
    );
  }

  @override
  List<Object?> get props => [
        id,
        title,
        displayName,
        artist,
        album,
        albumId,
        duration,
        durationInSeconds,
        gradientColors,
        isFavorite,
        bitrate,
        size,
        sizeInBytes,
        format,
        path,
        contentUri,
        albumArtUri,
        mimeType,
        dateAdded,
      ];
}
