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
