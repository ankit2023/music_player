import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/services.dart';

import '../../data/models/song_model.dart';
import '../../data/repositories/audio_repository.dart';
import '../../logic/audio/audio_library_cubit.dart';
import '../../logic/audio/audio_player_handler.dart';
import '../utils/di_injector.dart';

class HomeWidgetService {
  static const MethodChannel _channel = MethodChannel('com.music_player.widget');

  final AudioPlayerHandler _audioHandler;
  final AudioRepository _audioRepository;

  StreamSubscription? _songSub;
  StreamSubscription? _playbackSub;
  StreamSubscription? _repeatSub;
  StreamSubscription? _shuffleSub;
  StreamSubscription? _posSub;

  SongModel? _lastSong;
  Uint8List? _lastArtBytes;
  DateTime? _lastPosUpdateTime;

  HomeWidgetService(this._audioHandler, this._audioRepository) {
    _initChannel();
    _startListening();
    updateWidget();
  }

  void _initChannel() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onWidgetAction') {
        final action = call.arguments is Map ? call.arguments['action'] as String? : null;
        if (action == null) return;

        switch (action) {
          case 'com.music_player.ACTION_PLAY_PAUSE':
            if (_audioHandler.currentSong != null) {
              _audioHandler.togglePlayPause();
            } else {
              await _playFirstSongOrOpenApp();
            }
            break;
          case 'com.music_player.ACTION_NEXT':
            if (_audioHandler.currentSong != null) {
              _audioHandler.skipToNext();
            } else {
              await _playFirstSongOrOpenApp();
            }
            break;
          case 'com.music_player.ACTION_PREV':
            if (_audioHandler.currentSong != null) {
              _audioHandler.skipToPrevious();
            } else {
              await _playFirstSongOrOpenApp();
            }
            break;
          case 'com.music_player.ACTION_SHUFFLE':
            _audioHandler.toggleShuffle();
            break;
          case 'com.music_player.ACTION_REPEAT':
            _audioHandler.toggleRepeat();
            break;
        }
      } else if (call.method == 'onWidgetSeek') {
        final percentage = (call.arguments is Map ? call.arguments['percentage'] : null) as num?;
        if (percentage != null) {
          final totalMs = (_audioHandler.currentSong?.durationInSeconds ?? 0) * 1000;
          if (totalMs > 0) {
            final targetMs = (totalMs * percentage).clamp(0, totalMs).toInt();
            await _audioHandler.seek(Duration(milliseconds: targetMs));
          }
        }
      }
    });
  }

  Future<void> _playFirstSongOrOpenApp() async {
    try {
      final libraryCubit = sl<AudioLibraryCubit>();
      List<SongModel> songs = libraryCubit.state.songs;
      if (songs.isEmpty) {
        await libraryCubit.loadLibrary();
        songs = libraryCubit.state.songs;
      }
      if (songs.isNotEmpty) {
        await _audioHandler.playSong(songs.first, queue: songs);
      }
    } catch (_) {}
  }

  void _startListening() {
    // 1. Current song updates (loads artwork thumbnail)
    _songSub = _audioHandler.currentSongStream.listen((song) {
      updateWidget(newSong: song);
    });

    // 2. Playback state updates (playing / paused)
    _playbackSub = _audioHandler.playbackState.listen((_) {
      updateWidget();
    });

    // 3. Repeat mode updates
    _repeatSub = _audioHandler.repeatModeStream.listen((_) {
      updateWidget();
    });

    // 4. Shuffle mode updates
    _shuffleSub = _audioHandler.shuffleModeStream.listen((_) {
      updateWidget();
    });

    // 5. Playback position updates (throttled to 1 sec)
    _posSub = _audioHandler.player.positionStream.listen((pos) {
      final isPlaying = _audioHandler.playbackState.value.playing;
      if (!isPlaying) return;

      final now = DateTime.now();
      if (_lastPosUpdateTime == null ||
          now.difference(_lastPosUpdateTime!).inMilliseconds >= 1000) {
        _lastPosUpdateTime = now;
        updateWidget();
      }
    });
  }

  Future<void> updateWidget({SongModel? newSong}) async {
    final song = newSong ?? _audioHandler.currentSong;
    final playback = _audioHandler.playbackState.value;
    final isPlaying = playback.playing;
    final positionMs = _audioHandler.player.position.inMilliseconds;
    final durationMs = (song?.durationInSeconds ?? 0) * 1000;

    final repeatMode = switch (_audioHandler.currentRepeatMode) {
      PlayerRepeatMode.one => 'one',
      PlayerRepeatMode.off => 'off',
      PlayerRepeatMode.all => 'all',
    };
    final isShuffle = _audioHandler.isShuffleEnabled;

    if (song != null && (_lastSong == null || song.id != _lastSong?.id)) {
      _lastSong = song;
      _lastArtBytes = null; // Clear old artwork immediately

      // Immediately push update so title/artist change and old thumbnail is cleared at once
      _sendWidgetPayload(
        title: song.title.isNotEmpty ? song.title : 'Music Player',
        artist: song.artist.isNotEmpty ? song.artist : 'Select a song to play',
        durationMs: durationMs,
        positionMs: positionMs,
        isPlaying: isPlaying,
        repeatMode: repeatMode,
        isShuffle: isShuffle,
        artBytes: null,
      );

      try {
        final bytes = await _audioRepository.getSongThumbnail(
          song,
          width: 120,
          height: 120,
        );
        // Ensure this song is still the active one before committing artwork
        if (_lastSong?.id == song.id) {
          _lastArtBytes = bytes;
          _sendWidgetPayload(
            title: song.title.isNotEmpty ? song.title : 'Music Player',
            artist: song.artist.isNotEmpty ? song.artist : 'Select a song to play',
            durationMs: durationMs,
            positionMs: _audioHandler.player.position.inMilliseconds,
            isPlaying: _audioHandler.playbackState.value.playing,
            repeatMode: repeatMode,
            isShuffle: isShuffle,
            artBytes: _lastArtBytes,
          );
        }
      } catch (_) {
        _lastArtBytes = null;
      }
      return;
    } else if (song == null) {
      _lastSong = null;
      _lastArtBytes = null;
    }

    _sendWidgetPayload(
      title: song?.title.isNotEmpty == true ? song!.title : 'Music Player',
      artist: song?.artist.isNotEmpty == true ? song!.artist : 'Select a song to play',
      durationMs: durationMs,
      positionMs: positionMs,
      isPlaying: isPlaying,
      repeatMode: repeatMode,
      isShuffle: isShuffle,
      artBytes: _lastArtBytes,
    );
  }

  Future<void> _sendWidgetPayload({
    required String title,
    required String artist,
    required int durationMs,
    required int positionMs,
    required bool isPlaying,
    required String repeatMode,
    required bool isShuffle,
    required Uint8List? artBytes,
  }) async {
    try {
      await _channel.invokeMethod('updateWidget', {
        'title': title,
        'artist': artist,
        'durationMs': durationMs,
        'positionMs': positionMs,
        'isPlaying': isPlaying,
        'repeatMode': repeatMode,
        'isShuffle': isShuffle,
        'artworkBytes': artBytes,
      });
    } catch (_) {}
  }

  void dispose() {
    _songSub?.cancel();
    _playbackSub?.cancel();
    _repeatSub?.cancel();
    _shuffleSub?.cancel();
    _posSub?.cancel();
  }
}
