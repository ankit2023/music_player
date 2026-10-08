import 'dart:async';
import 'package:flutter/services.dart';

import '../../data/models/song_model.dart';
import '../../data/repositories/audio_repository.dart';
import '../../data/services/preference_service.dart';
import '../../data/services/storage_service.dart';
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

  SongModel? _lastSong;
  Uint8List? _lastArtBytes;

  HomeWidgetService(this._audioHandler, this._audioRepository) {
    _initChannel();
    _startListening();
    updateWidget();
    _checkPendingWidgetAction();
  }

  void _initChannel() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onWidgetAction') {
        final action = call.arguments is Map ? call.arguments['action'] as String? : null;
        if (action == null) return;
        await _handleAction(action);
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

  Future<void> _checkPendingWidgetAction() async {
    try {
      final action = await _channel.invokeMethod<String>('getPendingWidgetAction');
      if (action != null && action.isNotEmpty) {
        await _handleAction(action);
      }
    } catch (_) {}
  }

  Future<void> _handleAction(String action) async {
    switch (action) {
      case 'com.music_player.ACTION_PLAY_PAUSE':
        if (_audioHandler.currentSong != null) {
          await _audioHandler.togglePlayPause();
        } else {
          await _playFirstSongOrOpenApp();
        }
        break;
      case 'com.music_player.ACTION_NEXT':
        if (_audioHandler.currentSong != null) {
          await _audioHandler.skipToNext();
        } else {
          await _playFirstSongOrOpenApp();
        }
        break;
      case 'com.music_player.ACTION_PREV':
        if (_audioHandler.currentSong != null) {
          await _audioHandler.skipToPrevious();
        } else {
          await _playFirstSongOrOpenApp();
        }
        break;
      case 'com.music_player.ACTION_SHUFFLE':
        _audioHandler.toggleShuffle();
        break;
      case 'com.music_player.ACTION_REPEAT':
        await _audioHandler.toggleRepeat();
        break;
    }
  }

  Future<void> _playFirstSongOrOpenApp() async {
    try {
      // 1. If currently loaded song in player, toggle play
      if (_audioHandler.currentSong != null) {
        await _audioHandler.togglePlayPause();
        return;
      }

      // 2. Try last played song from persistent storage
      if (sl.isRegistered<PreferenceService>()) {
        final lastSong = sl<PreferenceService>().getLastPlayedSong();
        if (lastSong != null) {
          await _audioHandler.playSong(lastSong);
          return;
        }
      }

      // 3. Try loaded library songs
      if (sl.isRegistered<AudioLibraryCubit>()) {
        final libraryCubit = sl<AudioLibraryCubit>();
        List<SongModel> songs = libraryCubit.state.songs;
        if (songs.isNotEmpty) {
          await _audioHandler.playSong(songs.first, queue: songs);
          return;
        }
      }

      // 4. Try favorite / saved songs from storage
      if (sl.isRegistered<StorageService>()) {
        final cached = sl<StorageService>().getFavoriteSongs();
        if (cached.isNotEmpty) {
          await _audioHandler.playSong(cached.first, queue: cached);
          return;
        }
      }

      // 5. Try fetching audio files directly from repository
      final result = await _audioRepository.fetchAudioFiles();
      final fetchedSongs = result.getOrElse((_) => []);
      if (fetchedSongs.isNotEmpty) {
        await _audioHandler.playSong(fetchedSongs.first, queue: fetchedSongs);
        return;
      }

      // 6. If no songs found or permission required, launch the app directly
      await openApp();
    } catch (_) {
      await openApp();
    }
  }

  Future<void> openApp() async {
    try {
      await _channel.invokeMethod('openApp');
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
  }

  Future<void> updateWidget({SongModel? newSong}) async {
    var song = newSong ?? _audioHandler.currentSong;

    // If no active song, check if a last played song exists in preferences for initial widget display
    if (song == null && sl.isRegistered<PreferenceService>()) {
      song = sl<PreferenceService>().getLastPlayedSong();
    }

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
      await _sendWidgetPayload(
        title: song.title.isNotEmpty ? song.title : 'Music Player',
        artist: song.artist.isNotEmpty ? song.artist : 'Tap to play music',
        durationMs: durationMs,
        positionMs: positionMs,
        isPlaying: isPlaying,
        repeatMode: repeatMode,
        isShuffle: isShuffle,
        artBytes: null,
        songChanged: true,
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
          await _sendWidgetPayload(
            title: song.title.isNotEmpty ? song.title : 'Music Player',
            artist: song.artist.isNotEmpty ? song.artist : 'Tap to play music',
            durationMs: durationMs,
            positionMs: _audioHandler.player.position.inMilliseconds,
            isPlaying: _audioHandler.playbackState.value.playing,
            repeatMode: repeatMode,
            isShuffle: isShuffle,
            artBytes: _lastArtBytes,
            songChanged: true,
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

    // Playback state or control mode change: only send metadata and no new artwork bytes to avoid Binder IPC overhead
    await _sendWidgetPayload(
      title: song?.title.isNotEmpty == true ? song!.title : 'Music Player',
      artist: song?.artist.isNotEmpty == true ? song!.artist : 'Tap to play music',
      durationMs: durationMs,
      positionMs: positionMs,
      isPlaying: isPlaying,
      repeatMode: repeatMode,
      isShuffle: isShuffle,
      artBytes: null,
      songChanged: false,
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
    required bool songChanged,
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
        'songChanged': songChanged,
      });
    } catch (_) {}
  }

  void dispose() {
    _songSub?.cancel();
    _playbackSub?.cancel();
    _repeatSub?.cancel();
    _shuffleSub?.cancel();
  }
}
