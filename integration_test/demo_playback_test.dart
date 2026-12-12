import 'package:filmbuster/core/config/app_config.dart';
import 'package:filmbuster/presentation/features/detail/view/detail_screen.dart';
import 'package:filmbuster/presentation/features/detail/widgets/play_section.dart';
import 'package:filmbuster/presentation/features/player/view/player_screen.dart';
import 'package:filmbuster/presentation/widgets/app_buttons.dart';
import 'package:filmbuster/presentation/widgets/glass_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:media_kit_video/media_kit_video.dart';

import 'support/app_driver.dart';

const _title = 'Sintel';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group(
    'in demo mode',
    () {
      testWidgets('a demo film plays from Detail and Back returns to Detail', (
        tester,
      ) async {
        launchApp();

        await pumpUntilFound(tester, find.text('Demo'));
        await pumpUntilFound(tester, find.text('Open movies'));
        final card = posterCard(_title);
        await pumpUntilFound(tester, card);

        await tester.ensureVisible(card);
        await pumpUntil(
          tester,
          () => card.hitTestable().evaluate().isNotEmpty,
          description: 'the $_title poster to take taps',
        );
        await tester.tap(card);

        final play = find.descendant(
          of: find.byType(PlaySection),
          matching: find.byType(PrimaryButton),
        );
        await pumpUntilFound(tester, find.byType(DetailScreen));
        await pumpUntilFound(tester, play);
        await tester.ensureVisible(play);
        await tester.pump();
        await tester.tap(play);

        await pumpUntil(
          tester,
          () =>
              find.byType(PlayerScreen).evaluate().isNotEmpty ||
              find.byType(GlassSheet).evaluate().isNotEmpty,
          description: 'either PlayerScreen or GlassSheet',
        );
        if (find.byType(GlassSheet).evaluate().isNotEmpty) {
          final sheetPlay = find.descendant(
            of: find.byType(GlassSheet),
            matching: find.byType(PrimaryButton),
          );
          await pumpUntilFound(tester, sheetPlay);
          await tester.tap(sheetPlay);
        }

        await pumpUntilFound(tester, find.byType(PlayerScreen));
        await pumpUntilFound(
          tester,
          find.byType(Video),
          timeout: const Duration(seconds: 60),
        );
        final video = tester.widget<Video>(find.byType(Video)).controller;
        await pumpUntil(
          tester,
          () =>
              video.player.state.position > Duration.zero &&
              (video.rect.value?.width ?? 0) > 0,
          description: 'the first video frame',
          timeout: const Duration(seconds: 60),
        );
        debugPrint(
          '[it] position ${video.player.state.position}, '
          'texture ${video.rect.value}, '
          'video ${video.player.state.width}x${video.player.state.height}',
        );

        final back = find.byIcon(Icons.arrow_back).hitTestable();
        if (back.evaluate().isEmpty) {
          await tester.tapAt(tester.getCenter(find.byType(PlayerScreen)));
          await pumpUntilFound(
            tester,
            back,
            timeout: const Duration(seconds: 5),
          );
        }
        await tester.tap(back);
        await pumpUntil(
          tester,
          () => find.byType(PlayerScreen).evaluate().isEmpty,
          description: 'the player to close after a tap on Back',
          timeout: const Duration(seconds: 10),
        );

        expect(find.byType(DetailScreen), findsOneWidget);
        await pumpUntil(
          tester,
          () => play.hitTestable().evaluate().isNotEmpty,
          description: 'Detail with its Play button to be shown again',
        );
      });
    },
    skip: AppConfig.baseUrl != null
        ? 'Demo mode only: run without API_BASE_URL'
        : false,
  );
}
