import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/utils/di_injector.dart';
import '../../../data/models/song_model.dart';
import '../../../data/repositories/audio_repository.dart';

class SongAlbumArtView extends StatefulWidget {
  final SongModel song;
  final bool isPlaying;

  const SongAlbumArtView({
    super.key,
    required this.song,
    required this.isPlaying,
  });

  @override
  State<SongAlbumArtView> createState() => _SongAlbumArtViewState();
}

class _SongAlbumArtViewState extends State<SongAlbumArtView> {
  Uint8List? _thumbnailBytes;
  String? _cachedSongId;

  @override
  void initState() {
    super.initState();
    _loadThumbnail();
  }

  @override
  void didUpdateWidget(covariant SongAlbumArtView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.song.id != widget.song.id) {
      _loadThumbnail();
    }
  }

  Future<void> _loadThumbnail() async {
    final currentId = widget.song.id;
    if (_cachedSongId == currentId && _thumbnailBytes != null) return;

    _cachedSongId = currentId;

    try {
      final bytes = await sl<AudioRepository>().getSongThumbnail(
        widget.song,
        width: 600,
        height: 600,
      );
      if (mounted && _cachedSongId == currentId) {
        setState(() {
          _thumbnailBytes = bytes;
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final song = widget.song;
    final thumbnailBytes = _thumbnailBytes;

    return Center(
      child: thumbnailBytes != null && thumbnailBytes.isNotEmpty
          ? Container(
              width: 280.r,
              height: 280.r,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(32.r),
                boxShadow: [
                  BoxShadow(
                    color: song.gradientColors.first.withValues(alpha: 0.45),
                    blurRadius: 36,
                    spreadRadius: 4,
                    offset: const Offset(0, 14),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(32.r),
                child: Image.memory(
                  thumbnailBytes,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  cacheWidth: 600,
                  cacheHeight: 600,
                ),
              ),
            )
          : Container(
              width: 280.r,
              height: 280.r,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(32.r),
                gradient: LinearGradient(
                  colors: song.gradientColors,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Vinyl grooves decorative circles
                  Container(
                    width: 240.r,
                    height: 240.r,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.1),
                        width: 2,
                      ),
                    ),
                  ),
                  Container(
                    width: 180.r,
                    height: 180.r,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.15),
                        width: 2,
                      ),
                    ),
                  ),
                  Container(
                    width: 110.r,
                    height: 110.r,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.black.withValues(alpha: 0.25),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.3),
                        width: 3,
                      ),
                    ),
                    child: Center(
                      child: Icon(
                        Icons.music_note_rounded,
                        color: Colors.white,
                        size: 52.sp,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
