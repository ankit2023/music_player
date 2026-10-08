import 'dart:async';
import 'dart:math';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import '../../core/utils/di_injector.dart';
import '../../data/models/playlist_model.dart';
import '../../data/models/song_model.dart';
import '../../data/services/preference_service.dart';

enum PlayerRepeatMode {
  off,
  all,
  one,
}

class AudioPlayerHandler extends BaseAudioHandler with SeekHandler {
  final AudioPlayer _player = AudioPlayer();

  List<SongModel> _originalQueue = [];
  List<SongModel> _activeQueue = [];
  int _currentIndex = -1;
  SongModel? _currentSong;

  PlayerRepeatMode _repeatMode = PlayerRepeatMode.all;
  bool _isShuffle = false;
  bool _isHandlingCompletion = false;
  int _loadSongRequestId = 0;

  final _currentSongSubject = StreamController<SongModel?>.broadcast();
  Stream<SongModel?> get currentSongStream => _currentSongSubject.stream;

  final _repeatModeSubject = StreamController<PlayerRepeatMode>.broadcast();
  Stream<PlayerRepeatMode> get repeatModeStream => _repeatModeSubject.stream;

  final _shuffleModeSubject = StreamController<bool>.broadcast();
  Stream<bool> get shuffleModeStream => _shuffleModeSubject.stream;

  final _queueListSubject = StreamController<List<SongModel>>.broadcast();
  Stream<List<SongModel>> get queueListStream => _queueListSubject.stream;

  AudioPlayerHandler() {
    _initStreams();
  }

  /// Initialize saved song metadata for immediate display on cold start / home widget without starting playback
  void restoreSavedSong(SongModel savedSong) {
    if (_currentSong != null) return;
    _currentSong = savedSong;
    _originalQueue = [savedSong];
    _activeQueue = [savedSong];
    _currentIndex = 0;

    final validArtUri = (savedSong.albumArtUri != null &&
            savedSong.albumArtUri!.isNotEmpty &&
            !savedSong.albumArtUri!.startsWith('content://media/external/audio/albumart'))
        ? Uri.tryParse(savedSong.albumArtUri!)
        : null;

    final item = MediaItem(
      id: savedSong.id,
      album: savedSong.album,
      title: savedSong.title,
      artist: savedSong.artist,
      duration: Duration(seconds: savedSong.durationInSeconds),
      artUri: validArtUri,
    );
    mediaItem.add(item);
    _notifySongAndQueue();
    _broadcastState();
  }

  SongModel? get currentSong => _currentSong;
  List<SongModel> get currentQueue => List.unmodifiable(_activeQueue);
  PlayerRepeatMode get currentRepeatMode => _repeatMode;
  bool get isShuffleEnabled => _isShuffle;
  AudioPlayer get player => _player;

  void _initStreams() {
    // 1. Listen to player state (playing, buffering, completed) with error handling
    _player.playerStateStream.listen(
      (playerState) {
        _broadcastState();

        if (playerState.processingState == ProcessingState.completed) {
          if (!_isHandlingCompletion) {
            _isHandlingCompletion = true;
            _handleSongCompletion().whenComplete(() {
              _isHandlingCompletion = false;
            });
          }
        }
      },
      onError: (error) {
        debugPrint('playerStateStream error: $error');
      },
    );

    // 2. Listen to duration changes safely
    _player.durationStream.listen(
      (duration) {
        if (_currentSong != null && duration != null) {
          final currentItem = mediaItem.value;
          if (currentItem != null) {
            mediaItem.add(currentItem.copyWith(duration: duration));
          }
        }
      },
      onError: (error) {
        debugPrint('durationStream error: $error');
      },
    );

    // 3. Listen to playback events for audio focus / underlying errors
    _player.playbackEventStream.listen(
      (_) {},
      onError: (error) {
        debugPrint('playbackEventStream error: $error');
      },
    );
  }

  void _broadcastState() {
    final playing = _player.playing;
    final processingState = _player.processingState;

    AudioProcessingState audioProcessingState;
    switch (processingState) {
      case ProcessingState.idle:
        audioProcessingState = AudioProcessingState.idle;
        break;
      case ProcessingState.loading:
        audioProcessingState = AudioProcessingState.loading;
        break;
      case ProcessingState.buffering:
        audioProcessingState = AudioProcessingState.buffering;
        break;
      case ProcessingState.ready:
        audioProcessingState = AudioProcessingState.ready;
        break;
      case ProcessingState.completed:
        audioProcessingState = AudioProcessingState.completed;
        break;
    }

    // Dynamic notification controls based on state
    final controls = _buildMediaControls(playing);

    playbackState.add(
      PlaybackState(
        controls: controls,
        systemActions: const {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
          MediaAction.setRepeatMode,
          MediaAction.setShuffleMode,
        },
        androidCompactActionIndices: const [1, 2, 3], // Prev, Play/Pause, Next in compact view
        processingState: audioProcessingState,
        playing: playing,
        updatePosition: _player.position,
        bufferedPosition: _player.bufferedPosition,
        speed: _player.speed,
        queueIndex: _currentIndex,
        repeatMode: _mapToAudioServiceRepeatMode(_repeatMode),
        shuffleMode: _isShuffle
            ? AudioServiceShuffleMode.all
            : AudioServiceShuffleMode.none,
      ),
    );
  }

  List<MediaControl> _buildMediaControls(bool isPlaying) {
    // 1. Repeat Custom Control for Android Notification & Lock Screen
    final String repeatIcon;
    final String repeatLabel;
    switch (_repeatMode) {
      case PlayerRepeatMode.off:
        repeatIcon = 'drawable/ic_action_repeat_off';
        repeatLabel = 'Repeat Off';
        break;
      case PlayerRepeatMode.all:
        repeatIcon = 'drawable/ic_action_repeat_all';
        repeatLabel = 'Repeat All';
        break;
      case PlayerRepeatMode.one:
        repeatIcon = 'drawable/ic_action_repeat_one';
        repeatLabel = 'Single Repeat';
        break;
    }

    final repeatControl = MediaControl.custom(
      androidIcon: repeatIcon,
      label: repeatLabel,
      name: 'toggleRepeat',
    );

    // 2. Previous Control
    const previousControl = MediaControl.skipToPrevious;

    // 3. Play / Pause Control
    final playPauseControl = isPlaying ? MediaControl.pause : MediaControl.play;

    // 4. Next Control
    const nextControl = MediaControl.skipToNext;

    // 5. Shuffle Custom Control for Android Notification & Lock Screen
    final shuffleControl = MediaControl.custom(
      androidIcon: _isShuffle
          ? 'drawable/ic_action_shuffle_on'
          : 'drawable/ic_action_shuffle_off',
      label: _isShuffle ? 'Shuffle On' : 'Shuffle Off',
      name: 'toggleShuffle',
    );

    return [
      repeatControl,
      previousControl,
      playPauseControl,
      nextControl,
      shuffleControl,
    ];
  }

  AudioServiceRepeatMode _mapToAudioServiceRepeatMode(PlayerRepeatMode mode) {
    switch (mode) {
      case PlayerRepeatMode.off:
        return AudioServiceRepeatMode.none;
      case PlayerRepeatMode.all:
        return AudioServiceRepeatMode.all;
      case PlayerRepeatMode.one:
        return AudioServiceRepeatMode.one;
    }
  }

  // ==========================================
  // PLAYBACK CONTROL
  // ==========================================

  /// Play a specific song, optionally setting or updating the active queue
  Future<void> playSong(SongModel song, {List<SongModel>? queue}) async {
    try {
      if (sl.isRegistered<PreferenceService>()) {
        sl<PreferenceService>().saveLastPlayedSong(song);
      }
    } catch (_) {}

    if (queue != null && queue.isNotEmpty) {
      _originalQueue = List.from(queue);
      _rebuildActiveQueue(keepCurrentSong: song);
    } else if (_activeQueue.isEmpty) {
      _originalQueue = [song];
      _activeQueue = [song];
      _currentIndex = 0;
    }

    final index = _activeQueue.indexWhere(
      (s) => s.id == song.id || (s.path.isNotEmpty && s.path == song.path),
    );
    if (index >= 0) {
      _currentIndex = index;
    } else {
      _originalQueue = [song];
      _activeQueue = [song];
      _currentIndex = 0;
    }
    _currentSong = _activeQueue[_currentIndex];

    _notifySongAndQueue();
    await _loadAndPlayCurrentSong();
  }

  /// Play an entire playlist, strictly restricting the active queue to its songs
  Future<void> playPlaylist(
    PlaylistModel playlist, {
    int initialIndex = 0,
    bool shuffle = false,
  }) async {
    if (playlist.songs.isEmpty) return;

    _originalQueue = List.from(playlist.songs);
    _isShuffle = shuffle;
    if (!_shuffleModeSubject.isClosed) {
      _shuffleModeSubject.add(_isShuffle);
    }

    if (shuffle) {
      _rebuildActiveQueue();
      _currentIndex = 0;
    } else {
      _activeQueue = List.from(_originalQueue);
      _currentIndex = initialIndex.clamp(0, _activeQueue.length - 1);
    }

    _currentSong = _activeQueue[_currentIndex];
    try {
      if (_currentSong != null && sl.isRegistered<PreferenceService>()) {
        sl<PreferenceService>().saveLastPlayedSong(_currentSong!);
      }
    } catch (_) {}

    _notifySongAndQueue();
    await _loadAndPlayCurrentSong();
  }

  Future<void> _loadAndPlayCurrentSong() async {
    final song = _currentSong;
    if (song == null) return;
    final requestId = ++_loadSongRequestId;

    // Update MediaItem for system notification & lock screen
    // Filter out invalid/inaccessible legacy albumart content URIs
    final validArtUri = (song.albumArtUri != null &&
            song.albumArtUri!.isNotEmpty &&
            !song.albumArtUri!.startsWith('content://media/external/audio/albumart'))
        ? Uri.tryParse(song.albumArtUri!)
        : null;

    final item = MediaItem(
      id: song.id,
      album: song.album,
      title: song.title,
      artist: song.artist,
      duration: Duration(seconds: song.durationInSeconds),
      artUri: validArtUri,
    );
    mediaItem.add(item);

    try {
      if (song.contentUri != null && song.contentUri!.isNotEmpty) {
        await _player.setAudioSource(AudioSource.uri(Uri.parse(song.contentUri!)));
      } else if (song.path.isNotEmpty) {
        await _player.setFilePath(song.path);
      }
      if (requestId != _loadSongRequestId) return;

      await _player.setLoopMode(
        _repeatMode == PlayerRepeatMode.one ? LoopMode.one : LoopMode.off,
      );
      if (requestId != _loadSongRequestId) return;

      await _player.play();
    } catch (e) {
      debugPrint('Audio playback error: $e');
      if (requestId != _loadSongRequestId) return;
      if (song.path.isNotEmpty) {
        try {
          await _player.setFilePath(song.path);
          if (requestId != _loadSongRequestId) return;
          await _player.setLoopMode(
            _repeatMode == PlayerRepeatMode.one ? LoopMode.one : LoopMode.off,
          );
          if (requestId != _loadSongRequestId) return;
          await _player.play();
        } catch (_) {}
      }
    }
  }

  Future<void> _handleSongCompletion() async {
    if (_activeQueue.isEmpty) return;

    switch (_repeatMode) {
      case PlayerRepeatMode.off:
        // No Repeat: play the current song one time and then stop
        await _player.pause();
        await _player.seek(Duration.zero);
        _broadcastState();
        break;

      case PlayerRepeatMode.one:
        // Single Repeat: replay current song in a loop
        await _player.seek(Duration.zero);
        await _player.play();
        break;

      case PlayerRepeatMode.all:
        // Repeat: move to next song; strictly cycle only within current playlist / queue
        if (_currentIndex < _activeQueue.length - 1) {
          _currentIndex++;
        } else {
          if (_isShuffle) {
            _rebuildActiveQueue();
          }
          _currentIndex = 0;
        }
        _currentSong = _activeQueue[_currentIndex];
        _notifySongAndQueue();
        await _loadAndPlayCurrentSong();
        break;
    }
  }

  void _rebuildActiveQueue({SongModel? keepCurrentSong}) {
    if (_originalQueue.isEmpty) {
      _activeQueue = [];
      _currentIndex = -1;
      return;
    }

    if (_isShuffle) {
      final list = List<SongModel>.from(_originalQueue);
      final targetSong = keepCurrentSong ?? _currentSong;
      if (targetSong != null) {
        list.removeWhere((s) => s.id == targetSong.id);
        list.shuffle(Random());
        _activeQueue = [targetSong, ...list];
        _currentIndex = 0;
      } else {
        list.shuffle(Random());
        _activeQueue = list;
        _currentIndex = 0;
      }
    } else {
      _activeQueue = List.from(_originalQueue);
      final targetSong = keepCurrentSong ?? _currentSong;
      if (targetSong != null) {
        final idx = _activeQueue.indexWhere((s) => s.id == targetSong.id);
        _currentIndex = idx >= 0 ? idx : 0;
      }
    }
  }

  void _notifySongAndQueue() {
    if (!_currentSongSubject.isClosed) {
      _currentSongSubject.add(_currentSong);
    }
    if (!_queueListSubject.isClosed) {
      _queueListSubject.add(List.unmodifiable(_activeQueue));
    }
  }

  // ==========================================
  // AudioHandler Overrides
  // ==========================================

  @override
  Future<void> play() async {
    try {
      if (_currentSong == null) return;
      await _player.play();
    } catch (e) {
      debugPrint('AudioHandler play error: $e');
    }
  }

  @override
  Future<void> pause() async {
    try {
      await _player.pause();
    } catch (e) {
      debugPrint('AudioHandler pause error: $e');
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _player.stop();
      await super.stop();
    } catch (e) {
      debugPrint('AudioHandler stop error: $e');
    }
  }

  @override
  Future<void> seek(Duration position) async {
    try {
      await _player.seek(position);
      _broadcastState();
    } catch (e) {
      debugPrint('AudioHandler seek error: $e');
    }
  }

  @override
  Future<void> skipToNext() async {
    try {
      if (_activeQueue.isEmpty) return;

      if (_currentIndex < _activeQueue.length - 1) {
        _currentIndex++;
      } else {
        if (_isShuffle) _rebuildActiveQueue();
        _currentIndex = 0;
      }

      _currentSong = _activeQueue[_currentIndex];
      _notifySongAndQueue();
      await _loadAndPlayCurrentSong();
    } catch (e) {
      debugPrint('AudioHandler skipToNext error: $e');
    }
  }

  @override
  Future<void> skipToPrevious() async {
    try {
      if (_activeQueue.isEmpty) return;

      if (_player.position.inSeconds > 3) {
        await _player.seek(Duration.zero);
        return;
      }

      if (_currentIndex > 0) {
        _currentIndex--;
      } else {
        _currentIndex = _activeQueue.length - 1;
      }

      _currentSong = _activeQueue[_currentIndex];
      _notifySongAndQueue();
      await _loadAndPlayCurrentSong();
    } catch (e) {
      debugPrint('AudioHandler skipToPrevious error: $e');
    }
  }

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    await toggleRepeat();
  }

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    toggleShuffle();
  }

  @override
  Future<dynamic> customAction(String name, [Map<String, dynamic>? extras]) async {
    if (name == 'toggleRepeat') {
      await toggleRepeat();
      return true;
    } else if (name == 'toggleShuffle') {
      toggleShuffle();
      return true;
    }
    return super.customAction(name, extras);
  }

  /// Direct helper to toggle repeat mode: off -> all -> one -> off
  Future<void> toggleRepeat() async {
    switch (_repeatMode) {
      case PlayerRepeatMode.off:
        _repeatMode = PlayerRepeatMode.all;
        break;
      case PlayerRepeatMode.all:
        _repeatMode = PlayerRepeatMode.one;
        break;
      case PlayerRepeatMode.one:
        _repeatMode = PlayerRepeatMode.off;
        break;
    }
    try {
      await _player.setLoopMode(
        _repeatMode == PlayerRepeatMode.one ? LoopMode.one : LoopMode.off,
      );
    } catch (_) {}
    if (!_repeatModeSubject.isClosed) {
      _repeatModeSubject.add(_repeatMode);
    }
    _broadcastState();
  }

  /// Direct helper to toggle shuffle
  void toggleShuffle() {
    _isShuffle = !_isShuffle;
    if (!_shuffleModeSubject.isClosed) {
      _shuffleModeSubject.add(_isShuffle);
    }
    _rebuildActiveQueue(keepCurrentSong: _currentSong);
    if (!_queueListSubject.isClosed) {
      _queueListSubject.add(List.unmodifiable(_activeQueue));
    }
    _broadcastState();
  }

  /// Direct helper to toggle play / pause
  Future<void> togglePlayPause() async {
    try {
      if (_player.processingState == ProcessingState.completed) {
        await _player.seek(Duration.zero);
        await _player.play();
      } else if (_player.playing) {
        await pause();
      } else {
        if (_currentSong == null) {
          // If no song loaded yet, play first available
          return;
        }
        if (_player.processingState == ProcessingState.idle) {
          await _loadAndPlayCurrentSong();
        } else {
          await play();
        }
      }
    } catch (e) {
      debugPrint('AudioHandler togglePlayPause error: $e');
    }
  }

  Future<void> dispose() async {
    try {
      await _player.dispose();
      await _currentSongSubject.close();
      await _repeatModeSubject.close();
      await _shuffleModeSubject.close();
      await _queueListSubject.close();
    } catch (_) {}
  }
}
