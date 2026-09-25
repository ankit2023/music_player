import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'song_model.dart';

class PlaylistModel extends Equatable {
  final String id;
  final String name;
  final String description;
  final List<Color> gradientColors;
  final IconData icon;
  final List<SongModel> songs;

  const PlaylistModel({
    required this.id,
    required this.name,
    required this.description,
    required this.gradientColors,
    required this.icon,
    required this.songs,
  });

  int get songCount => songs.length;

  PlaylistModel copyWith({
    String? id,
    String? name,
    String? description,
    List<Color>? gradientColors,
    IconData? icon,
    List<SongModel>? songs,
  }) {
    return PlaylistModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      gradientColors: gradientColors ?? this.gradientColors,
      icon: icon ?? this.icon,
      songs: songs ?? this.songs,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'gradientColors': gradientColors.map((c) => c.toARGB32()).toList(),
      'iconCodePoint': icon.codePoint,
      'songs': songs.map((s) => s.toJson()).toList(),
    };
  }

  factory PlaylistModel.fromJson(Map<String, dynamic> json) {
    final colorsList = (json['gradientColors'] as List<dynamic>?)
        ?.map((c) => Color((c as num).toInt()))
        .toList();
    final songsList = (json['songs'] as List<dynamic>?)
        ?.map((s) => SongModel.fromJson(s as Map<String, dynamic>))
        .toList();
    final iconCode = (json['iconCodePoint'] as num?)?.toInt() ?? Icons.album_rounded.codePoint;

    return PlaylistModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Playlist',
      description: json['description']?.toString() ?? '',
      gradientColors: (colorsList != null && colorsList.isNotEmpty)
          ? colorsList
          : const [Color(0xFF6366F1), Color(0xFFA855F7)],
      // ignore: non_const_argument_for_const_parameter
      icon: IconData(iconCode, fontFamily: 'MaterialIcons'),
      songs: songsList ?? [],
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        description,
        gradientColors,
        icon,
        songs,
      ];
}
