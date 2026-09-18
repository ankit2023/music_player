import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/utils/di_injector.dart';
import '../../../data/models/song_model.dart';
import '../../../data/repositories/audio_repository.dart';

class SongAlbumArtView extends StatelessWidget {
  final SongModel song;
  final bool isPlaying;

  const SongAlbumArtView({
    super.key,
    required this.song,
    required this.isPlaying,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: FutureBuilder<Uint8List?>(
        future: sl<AudioRepository>().getSongThumbnail(song, width: 600, height: 600),
        builder: (context, snapshot) {
          final thumbnailBytes = snapshot.data;

          if (thumbnailBytes != null && thumbnailBytes.isNotEmpty) {
            return Container(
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
                ),
              ),
            );
          }

          // Fallback to vinyl groove styling with gradient
          return Container(
            width: 280.r,
            height: 280.r,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(32.r),
              gradient: LinearGradient(
                colors: song.gradientColors,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: song.gradientColors.first.withValues(alpha: 0.45),
                  blurRadius: 36,
                  spreadRadius: 4,
                  offset: const Offset(0, 14),
                ),
              ],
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
          );
        },
      ),
    );
  }
}
