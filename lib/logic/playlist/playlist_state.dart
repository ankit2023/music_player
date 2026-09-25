import 'package:equatable/equatable.dart';
import '../../data/models/playlist_model.dart';

enum PlaylistStatus { initial, loading, loaded, error }

class PlaylistState extends Equatable {
  final PlaylistStatus status;
  final List<PlaylistModel> playlists;
  final String? errorMessage;

  const PlaylistState({
    this.status = PlaylistStatus.initial,
    this.playlists = const [],
    this.errorMessage,
  });

  PlaylistState copyWith({
    PlaylistStatus? status,
    List<PlaylistModel>? playlists,
    String? errorMessage,
  }) {
    return PlaylistState(
      status: status ?? this.status,
      playlists: playlists ?? this.playlists,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, playlists, errorMessage];
}
