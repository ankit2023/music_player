import 'package:flutter/material.dart';
import '../../data/models/onboarding_step_model.dart';
import '../../data/models/playlist_model.dart';
import '../../data/models/song_model.dart';

abstract final class MockData {
  static final List<SongModel> songs = [
    const SongModel(
      id: '1',
      title: 'Midnight City Lights',
      artist: 'Kavinsky & The Midnight',
      album: 'OutRun Nostalgia',
      duration: '03:45',
      durationInSeconds: 225,
      gradientColors: [Color(0xFF6366F1), Color(0xFFA855F7)],
      isFavorite: true,
      bitrate: '320 kbps',
      size: '8.6 MB',
      format: 'FLAC Audio',
    ),
    const SongModel(
      id: '2',
      title: 'Cyberpunk Horizon',
      artist: 'Dynatron',
      album: 'Escape Velocity',
      duration: '04:12',
      durationInSeconds: 252,
      gradientColors: [Color(0xFF06B6D4), Color(0xFF3B82F6)],
      isFavorite: false,
      bitrate: '320 kbps',
      size: '9.8 MB',
      format: 'MP3 Audio',
    ),
    const SongModel(
      id: '3',
      title: 'Neon Sunset Drift',
      artist: 'Lazerhawk',
      album: 'Redline Dreams',
      duration: '03:20',
      durationInSeconds: 200,
      gradientColors: [Color(0xFFF43F5E), Color(0xFFFB923C)],
      isFavorite: true,
      bitrate: '320 kbps',
      size: '7.8 MB',
      format: 'AAC Audio',
    ),
    const SongModel(
      id: '4',
      title: 'Starry Reverie',
      artist: 'Timecop1983',
      album: 'Night Drive',
      duration: '05:04',
      durationInSeconds: 304,
      gradientColors: [Color(0xFF8B5CF6), Color(0xFFEC4899)],
      isFavorite: true,
      bitrate: '320 kbps',
      size: '11.5 MB',
      format: 'FLAC Audio',
    ),
    const SongModel(
      id: '5',
      title: 'Ocean Breeze Acoustic',
      artist: 'Acoustic Waves',
      album: 'Morning Coffee Sessions',
      duration: '02:58',
      durationInSeconds: 178,
      gradientColors: [Color(0xFF10B981), Color(0xFF14B8A6)],
      isFavorite: false,
      bitrate: '256 kbps',
      size: '6.9 MB',
      format: 'MP3 Audio',
    ),
    const SongModel(
      id: '6',
      title: 'Electric Euphoria',
      artist: 'Carpenter Brut',
      album: 'Trilogy Live',
      duration: '04:35',
      durationInSeconds: 275,
      gradientColors: [Color(0xFFEF4444), Color(0xFF7C3AED)],
      isFavorite: true,
      bitrate: '320 kbps',
      size: '10.2 MB',
      format: 'FLAC Audio',
    ),
    const SongModel(
      id: '7',
      title: 'Cosmic Voyage',
      artist: 'Stellardrone',
      album: 'Light Years Away',
      duration: '06:18',
      durationInSeconds: 378,
      gradientColors: [Color(0xFF4F46E5), Color(0xFF06B6D4)],
      isFavorite: false,
      bitrate: '320 kbps',
      size: '14.4 MB',
      format: 'WAV Audio',
    ),
    const SongModel(
      id: '8',
      title: 'Golden Hour Memories',
      artist: 'Tycho',
      album: 'Epoch Horizons',
      duration: '04:45',
      durationInSeconds: 285,
      gradientColors: [Color(0xFFF59E0B), Color(0xFFF97316)],
      isFavorite: true,
      bitrate: '320 kbps',
      size: '10.8 MB',
      format: 'MP3 Audio',
    ),
  ];

  static List<SongModel> get favoriteSongs =>
      songs.where((s) => s.isFavorite).toList();

  static final List<PlaylistModel> playlists = [
    PlaylistModel(
      id: 'p1',
      name: 'Synthwave & Cyberpunk',
      description: 'Futuristic retrowave beats for nighttime coding and driving.',
      gradientColors: const [Color(0xFF6366F1), Color(0xFFA855F7)],
      icon: Icons.graphic_eq_rounded,
      songs: [songs[0], songs[1], songs[2], songs[5]],
    ),
    PlaylistModel(
      id: 'p2',
      name: 'Midnight Chill & Lo-Fi',
      description: 'Mellow soothing frequencies to relax and unwind.',
      gradientColors: const [Color(0xFF06B6D4), Color(0xFF3B82F6)],
      icon: Icons.nightlight_round,
      songs: [songs[3], songs[4], songs[7]],
    ),
    PlaylistModel(
      id: 'p3',
      name: 'Gym High Energy Workout',
      description: 'Heavy basslines and fast BPM tracks to crush PRs.',
      gradientColors: const [Color(0xFFEF4444), Color(0xFFF97316)],
      icon: Icons.bolt_rounded,
      songs: [songs[0], songs[2], songs[5]],
    ),
    PlaylistModel(
      id: 'p4',
      name: 'Focus & Deep Study',
      description: 'Instrumental ambiences for deep concentration.',
      gradientColors: const [Color(0xFF10B981), Color(0xFF06B6D4)],
      icon: Icons.psychology_rounded,
      songs: [songs[4], songs[6], songs[7]],
    ),
    PlaylistModel(
      id: 'p5',
      name: 'Acoustic Vibes & Cafe',
      description: 'Warm acoustic strings and peaceful vocals.',
      gradientColors: const [Color(0xFFF59E0B), Color(0xFFEC4899)],
      icon: Icons.coffee_rounded,
      songs: [songs[4], songs[7]],
    ),
  ];

  static final List<OnboardingStepModel> onboardingSteps = [
    const OnboardingStepModel(
      title: 'Smart Offline Library',
      subtitle:
          'Scan and organize all your local audio files instantly with blazing fast indexing and metadata extraction.',
      icon: Icons.library_music_rounded,
      gradientColors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
      highlightTag: 'Instant Sync',
    ),
    const OnboardingStepModel(
      title: 'Hi-Fi Audio Experience',
      subtitle:
          'Crystal clear playback supporting FLAC, WAV, AAC, and MP3 with dynamic 10-band equalizer presets.',
      icon: Icons.surround_sound_rounded,
      gradientColors: [Color(0xFF06B6D4), Color(0xFF3B82F6)],
      highlightTag: 'Studio Sound',
    ),
    const OnboardingStepModel(
      title: 'Custom Dynamic Themes',
      subtitle:
          'Personalize your player with dark mode, OLED black, and custom accent colors tailored to your style.',
      icon: Icons.palette_rounded,
      gradientColors: [Color(0xFFEC4899), Color(0xFFF43F5E)],
      highlightTag: 'Fully Adaptive',
    ),
    const OnboardingStepModel(
      title: 'Smart Queuing & Playlists',
      subtitle:
          'Create curated collections, reorder queues on the fly, and discover your favorites seamlessly.',
      icon: Icons.queue_music_rounded,
      gradientColors: [Color(0xFF10B981), Color(0xFF059669)],
      highlightTag: 'Effortless Control',
    ),
  ];
}
