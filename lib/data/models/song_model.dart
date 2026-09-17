import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

class SongModel extends Equatable {
  final String id;
  final String title;
  final String artist;
  final String album;
  final String duration;
  final int durationInSeconds;
  final List<Color> gradientColors;
  final bool isFavorite;
  final String bitrate;
  final String size;
  final String format;
  final String path;

  const SongModel({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.duration,
    required this.durationInSeconds,
    required this.gradientColors,
    this.isFavorite = false,
    this.bitrate = '320 kbps',
    this.size = '8.4 MB',
    this.format = 'MP3 Audio',
    this.path = '/storage/emulated/0/Music/',
  });

  SongModel copyWith({
    String? id,
    String? title,
    String? artist,
    String? album,
    String? duration,
    int? durationInSeconds,
    List<Color>? gradientColors,
    bool? isFavorite,
    String? bitrate,
    String? size,
    String? format,
    String? path,
  }) {
    return SongModel(
      id: id ?? this.id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      duration: duration ?? this.duration,
      durationInSeconds: durationInSeconds ?? this.durationInSeconds,
      gradientColors: gradientColors ?? this.gradientColors,
      isFavorite: isFavorite ?? this.isFavorite,
      bitrate: bitrate ?? this.bitrate,
      size: size ?? this.size,
      format: format ?? this.format,
      path: path ?? this.path,
    );
  }

  @override
  List<Object?> get props => [
        id,
        title,
        artist,
        album,
        duration,
        durationInSeconds,
        gradientColors,
        isFavorite,
        bitrate,
        size,
        format,
        path,
      ];
}
