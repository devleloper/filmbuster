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

  testWidgets(
    'TelegramMovieLoader shows stage label, percent, and rotates facts',
    (tester) async {
      const facts = [
        MovieFact(
          text: 'First production fact about the open movie.',
          source: 'kinopoisk',
        ),
        MovieFact(
          text: 'Second production fact about the musical score.',
          source: 'imdb',
        ),
      ];

      await tester.pumpWidget(
        inApp(
          const TelegramMovieLoader(
            stage: PlayerLoadingStage.preparing,
            progress: 0.52,
            facts: facts,
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(TelegramLoadingRing), findsOneWidget);
      expect(find.text('Preparing video stream…'), findsOneWidget);
      expect(find.text('52%'), findsOneWidget);
      expect(find.text(facts[0].text), findsOneWidget);
      expect(find.textContaining('Kinopoisk'), findsOneWidget);

      await tester.pump(const Duration(seconds: 6));
      await tester.pump(const Duration(milliseconds: 700));

      expect(find.text(facts[1].text), findsOneWidget);
      expect(find.textContaining('IMDb'), findsOneWidget);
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
      movieFacts: [
        MovieFact(
          text: 'Sintel was rendered in Amsterdam using Blender.',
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
    // Advance mid-way into the black cinema beat (curtain active).
    await tester.pump(const Duration(milliseconds: 420));
    expect(find.byType(TelegramMovieLoader), findsNothing);

    // Finish the curtain fade-out cleanly.
    await tester.pump(const Duration(milliseconds: 700));
    await unmountApp(tester);
  });
}
