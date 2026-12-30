import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:filmbuster/domain/models/movie_fact.dart';
import 'package:filmbuster/domain/models/player_source.dart';
import 'package:filmbuster/presentation/features/player/bloc/player_bloc.dart';
import 'package:filmbuster/presentation/features/player/bloc/player_event.dart';
import 'package:filmbuster/presentation/features/player/bloc/player_state.dart';
import 'package:filmbuster/presentation/features/player/layouts/player_layout.dart';
import 'package:filmbuster/presentation/features/player/models/player_notice.dart';
import 'package:filmbuster/presentation/features/player/widgets/telegram_movie_loader.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/app.dart';
import '../../../support/fake_playback_engine.dart';
import '../../../support/inter.dart';
import '../../../support/player_overlay_harness.dart';
import '../../../support/test_view.dart';

class _MockPlayerBloc extends MockBloc<PlayerEvent, PlayerState>
    implements PlayerBloc {}

void main() {
  setUpAll(loadInter);

  const sampleFacts = [
    MovieFact(
      text: 'Crafted in Amsterdam by the Project Durian team.',
      source: 'kinopoisk',
    ),
    MovieFact(
      text: 'Directed by Colin Levy · score by Jan Morgenstern.',
      source: 'imdb',
    ),
  ];

  const mixedLengthFacts = [
    MovieFact(text: 'Short fact that fits cleanly on phones.', source: 'imdb'),
    MovieFact(
      text:
          'A much longer production trivia sentence intended for desktop and web layouts where ample horizontal width keeps every detail comfortably readable without truncation.',
      source: 'wikipedia',
    ),
  ];

  for (final (name, size) in const [
    ('iOS portrait', Size(390, 844)),
    ('iOS landscape', Size(844, 390)),
    ('desktop', Size(1440, 900)),
  ]) {
    testWidgets(
      'TelegramMovieLoader fits $name without overflow and rotates facts',
      (tester) async {
        useViewSize(tester, size);
        await tester.pumpWidget(
          inApp(
            const TelegramMovieLoader(
              animationAsset: 'assets/animations/cat.json',
              stage: PlayerLoadingStage.preparing,
              progress: 0.52,
              facts: sampleFacts,
            ),
          ),
        );
        await tester.pump();

        expect(find.byType(TelegramStickerAnimation), findsOneWidget);
        expect(find.text('Preparing video stream…'), findsOneWidget);
        expect(find.text('52%'), findsOneWidget);
        expect(find.text(sampleFacts[0].text), findsOneWidget);
        expect(find.text('Kinopoisk'), findsOneWidget);

        await tester.pump(const Duration(seconds: 6));
        await tester.pump(const Duration(milliseconds: 700));

        expect(find.text(sampleFacts[1].text), findsOneWidget);
        expect(find.text('IMDb'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await unmountApp(tester);
      },
    );
  }

  test('selectFactsForViewport filters long facts on phones only', () {
    final portrait = TelegramMovieLoader.selectFactsForViewport(
      mixedLengthFacts,
      isCompactPhone: true,
      isShortLandscape: false,
    );
    expect(portrait, [mixedLengthFacts[0]]);

    final landscape = TelegramMovieLoader.selectFactsForViewport(
      mixedLengthFacts,
      isCompactPhone: false,
      isShortLandscape: true,
    );
    expect(landscape, [mixedLengthFacts[0]]);

    final desktop = TelegramMovieLoader.selectFactsForViewport(
      mixedLengthFacts,
      isCompactPhone: false,
      isShortLandscape: false,
    );
    expect(desktop, mixedLengthFacts);
  });

  testWidgets(
    'TelegramMovieLoader shows long facts on desktop, short on phone',
    (tester) async {
      useViewSize(tester, const Size(390, 844));
      await tester.pumpWidget(
        inApp(
          const TelegramMovieLoader(
            animationAsset: 'assets/animations/cat.json',
            stage: PlayerLoadingStage.connecting,
            progress: 0.28,
            facts: mixedLengthFacts,
          ),
        ),
      );
      await tester.pump();
      expect(find.text(mixedLengthFacts[0].text), findsOneWidget);
      expect(find.text(mixedLengthFacts[1].text), findsNothing);
      await tester.pump(const Duration(seconds: 6));
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.text(mixedLengthFacts[0].text), findsOneWidget);
      await unmountApp(tester);

      useViewSize(tester, const Size(1440, 900));
      await tester.pumpWidget(
        inApp(
          const TelegramMovieLoader(
            animationAsset: 'assets/animations/cat.json',
            stage: PlayerLoadingStage.connecting,
            progress: 0.28,
            facts: mixedLengthFacts,
          ),
        ),
      );
      await tester.pump();
      expect(find.text(mixedLengthFacts[0].text), findsOneWidget);
      await tester.pump(const Duration(seconds: 6));
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.text(mixedLengthFacts[1].text), findsOneWidget);
      await unmountApp(tester);
    },
  );

  testWidgets('PlayerLayout runs dip-to-black curtain when loading completes', (
    tester,
  ) async {
    useViewSize(tester, const Size(1280, 720));
    final bloc = _MockPlayerBloc();
    const initial = PlayerState(
      movieTitle: 'Sintel',
      loading: true,
      loadingStage: PlayerLoadingStage.buffering,
      loadingProgress: 0.78,
      loadingAnimationAsset: 'assets/animations/wethreebears.json',
      movieFacts: [
        MovieFact(
          text: 'Rendered in Amsterdam using Blender.',
          source: 'wikipedia',
        ),
      ],
    );
    const ready = PlayerState(
      loading: false,
      loadingStage: PlayerLoadingStage.ready,
      loadingProgress: 1.0,
      playback: samplePlayback,
      movieTitle: 'Sintel',
      currentSource: PlayerSource(
        url: 'https://example.org/sintel.mp4',
        label: '1080p',
      ),
    );

    final controller = StreamController<PlayerState>.broadcast();
    addTearDown(controller.close);
    whenListen(bloc, controller.stream, initialState: initial);

    final video = SilentVideoController();
    await tester.pumpWidget(
      inApp(
        BlocProvider<PlayerBloc>.value(
          value: bloc,
          child: PlayerLayout(
            commands: CallbackPlayerCommands(),
            videoController: () => video,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(TelegramMovieLoader), findsOneWidget);
    expect(find.text('Buffering first frames…'), findsOneWidget);
    expect(find.text('78%'), findsOneWidget);

    controller.add(ready);
    await tester.pump();
    // Mid-way into the black cinema beat.
    await tester.pump(const Duration(milliseconds: 420));
    expect(find.byType(TelegramMovieLoader), findsNothing);

    // Finish the curtain fade-out cleanly.
    await tester.pump(const Duration(milliseconds: 700));
    await unmountApp(tester);
  });
}
