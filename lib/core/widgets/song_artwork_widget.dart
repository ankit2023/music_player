import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../data/models/song_model.dart';
import '../../data/repositories/audio_repository.dart';
import '../utils/di_injector.dart';

/// In-memory cache for song artwork bytes to avoid redundant native IPC calls.
final Map<String, Uint8List?> _artworkMemoryCache = {};

class SongArtworkWidget extends StatefulWidget {
  final SongModel song;
  final double size;
  final BorderRadius? borderRadius;
  final bool showGlow;
  final int qualitySize;

  const SongArtworkWidget({
    super.key,
    required this.song,
    required this.size,
    this.borderRadius,
    this.showGlow = false,
    this.qualitySize = 300,
  });

  /// Clear the thumbnail cache if needed
  static void clearCache() {
    _artworkMemoryCache.clear();
  }

  @override
  State<SongArtworkWidget> createState() => _SongArtworkWidgetState();
}

class _SongArtworkWidgetState extends State<SongArtworkWidget> {
  Uint8List? _cachedBytes;

  @override
  void initState() {
    super.initState();
    _loadThumbnail();
  }

  @override
  void didUpdateWidget(covariant SongArtworkWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.song.id != widget.song.id || oldWidget.song.path != widget.song.path) {
      _loadThumbnail();
    }
  }

  void _loadThumbnail() {
    final cacheKey = widget.song.id.isNotEmpty ? widget.song.id : widget.song.path;
    if (_artworkMemoryCache.containsKey(cacheKey)) {
      _cachedBytes = _artworkMemoryCache[cacheKey];
      return;
    }

    sl<AudioRepository>()
        .getSongThumbnail(
          widget.song,
          width: widget.qualitySize,
          height: widget.qualitySize,
        )
        .then((bytes) {
          if (mounted) {
            _artworkMemoryCache[cacheKey] = bytes;
            setState(() {
              _cachedBytes = bytes;
            });
          } else {
            _artworkMemoryCache[cacheKey] = bytes;
          }
        })
        .catchError((_) {
          if (mounted) {
            setState(() {
              _cachedBytes = null;
            });
          }
        });
  }

  @override
  Widget build(BuildContext context) {
    final radius = widget.borderRadius ?? BorderRadius.circular(12);

    Widget content;
    if (_cachedBytes != null && _cachedBytes!.isNotEmpty) {
      content = ClipRRect(
        borderRadius: radius,
        child: Image.memory(
          _cachedBytes!,
          width: widget.size,
          height: widget.size,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => _buildFallback(radius),
        ),
      );
    } else {
      content = _buildFallback(radius);
    }

    if (widget.showGlow) {
      return Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: widget.song.gradientColors.first.withValues(alpha: 0.4),
              blurRadius: 28,
              spreadRadius: 2,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: content,
      );
    }

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: content,
    );
  }

  Widget _buildFallback(BorderRadius radius) {
    return Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          colors: widget.song.gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Icon(
          Icons.music_note_rounded,
          color: Colors.white.withValues(alpha: 0.9),
          size: widget.size * 0.48,
        ),
      ),
    );
  }
}
