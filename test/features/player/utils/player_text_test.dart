import 'package:filmbuster/l10n/app_localizations_en.dart';
import 'package:filmbuster/l10n/app_localizations_ru.dart';
import 'package:filmbuster/presentation/features/player/models/player_notice.dart';
import 'package:filmbuster/presentation/features/player/utils/player_text.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final english = AppLocalizationsEn();
  final russian = AppLocalizationsRu();

  test('each notice says what happened and what comes next', () {
    expect(
      {
        for (final notice in PlayerNotice.values)
          notice: english.playerNotice(notice, quality: '720p'),
      },
      {
        PlayerNotice.sourceStopped:
            'This source stopped responding. Try another one.',
        PlayerNotice.playerStuck:
            'The player stopped responding. Reconnecting.',
        PlayerNotice.previousQualityKept: 'Couldn’t switch. Playing 720p',
      },
    );
  });

  test('a wait names its reason, or buffering when none is known', () {
    expect(english.playerWait(PlayerWait.fileReady), 'Getting the file ready…');
    expect(english.playerWait(PlayerWait.network), 'Waiting for the network…');
    expect(english.playerWait(null), 'Buffering…');
  });

  test('messages follow the language of the app', () {
    for (final notice in PlayerNotice.values) {
      expect(
        russian.playerNotice(notice, quality: '720p'),
        isNot(english.playerNotice(notice, quality: '720p')),
        reason: '$notice',
      );
    }
    for (final wait in [...PlayerWait.values, null]) {
      expect(
        russian.playerWait(wait),
        isNot(english.playerWait(wait)),
        reason: '$wait',
      );
    }
  });
}
