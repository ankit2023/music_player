import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

class OnboardingStepModel extends Equatable {
  final String title;
  final String subtitle;
  final IconData icon;
  final List<Color> gradientColors;
  final String highlightTag;

  const OnboardingStepModel({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.gradientColors,
    required this.highlightTag,
  });

  static const List<OnboardingStepModel> defaultSteps = [
    OnboardingStepModel(
      title: 'Smart Offline Library',
      subtitle:
          'Scan and organize all your local audio files instantly with blazing fast indexing and metadata extraction via Android MediaStore.',
      icon: Icons.library_music_rounded,
      gradientColors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
      highlightTag: 'Instant Sync',
    ),
    OnboardingStepModel(
      title: 'Hi-Fi Audio Experience',
      subtitle:
          'Crystal clear playback supporting FLAC, WAV, AAC, and MP3 with real device path and format detection.',
      icon: Icons.surround_sound_rounded,
      gradientColors: [Color(0xFF06B6D4), Color(0xFF3B82F6)],
      highlightTag: 'Studio Sound',
    ),
    OnboardingStepModel(
      title: 'Direct Storage Management',
      subtitle:
          'Rename or delete audio files directly on your internal storage or SD card with verified file system synchronization.',
      icon: Icons.storage_rounded,
      gradientColors: [Color(0xFFEC4899), Color(0xFFF43F5E)],
      highlightTag: 'Total Control',
    ),
    OnboardingStepModel(
      title: 'Custom Collections & Themes',
      subtitle:
          'Create curated collections, favorites, and personalize your player with adaptive vibrant gradients.',
      icon: Icons.palette_rounded,
      gradientColors: [Color(0xFF10B981), Color(0xFF059669)],
      highlightTag: 'Effortless Style',
    ),
  ];

  @override
  List<Object?> get props => [
        title,
        subtitle,
        icon,
        gradientColors,
        highlightTag,
      ];
}
