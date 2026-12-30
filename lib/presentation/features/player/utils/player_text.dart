import '../../../../l10n/l10n.dart';
import '../models/player_notice.dart';

/// The player's messages in the user's language.
extension PlayerText on AppLocalizations {
  /// [quality] names the source that plays on.
  String playerNotice(PlayerNotice notice, {required String quality}) =>
      switch (notice) {
        PlayerNotice.sourceStopped => playerErrorSourceStalled,
        PlayerNotice.playerStuck => playerErrorStalled,
        PlayerNotice.previousQualityKept => playerErrorQualitySwitch(quality),
      };

  String playerWait(PlayerWait? wait) => switch (wait) {
    PlayerWait.fileReady => playerWaitingFileReady,
    PlayerWait.network => playerWaitingNetwork,
    null => playerBuffering,
  };

  /// Stage-aware message shown while the player opens a film.
  /// Preserves [playerWait] when waiting on the server and [playerLoading]
  /// for the initial state.
  String playerLoadingLabel(PlayerLoadingStage stage, PlayerWait? wait) {
    if (wait != null) return playerWait(wait);
    return switch (stage) {
      PlayerLoadingStage.initial => playerLoading,
      PlayerLoadingStage.connecting => playerStageConnecting,
      PlayerLoadingStage.preparing => playerStagePreparing,
      PlayerLoadingStage.buffering => playerStageBuffering,
      PlayerLoadingStage.ready => playerStageReady,
    };
  }

  /// Localized attribution badge for a movie fact source.
  String playerFactSourceLabel(String source) => switch (source) {
    'kinopoisk' => playerFactSourceKinopoisk,
    'imdb' => playerFactSourceImdb,
    'wikipedia' => playerFactSourceWikipedia,
    _ => playerFactSourceTmdb,
  };
}
