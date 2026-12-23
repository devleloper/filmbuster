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
}
