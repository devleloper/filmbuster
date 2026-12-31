import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:filmbuster/core/error/app_failure.dart';
import 'package:filmbuster/domain/models/player_source.dart';
import 'package:filmbuster/domain/models/tmdb_movie.dart';
import 'package:filmbuster/presentation/features/player/bloc/player_bloc.dart';
import 'package:filmbuster/presentation/features/player/bloc/player_event.dart';
import 'package:filmbuster/presentation/features/player/bloc/player_state.dart';
import 'package:filmbuster/presentation/features/player/layouts/player_layout.dart';
import 'package:filmbuster/presentation/features/player/models/player_notice.dart';
import 'package:filmbuster/presentation/features/player/widgets/buffering_indicator.dart';
import 'package:filmbuster/presentation/features/player/widgets/overlay/player_controls.dart';
import 'package:filmbuster/presentation/features/player/widgets/overlay/player_preferences.dart';
import 'package:filmbuster/presentation/features/player/widgets/overlay/player_stage.dart';
import 'package:filmbuster/presentation/features/player/widgets/overlay/player_transport.dart';
import 'package:filmbuster/presentation/features/player/widgets/playback_error_view.dart';
import 'package:filmbuster/presentation/features/player/widgets/player_backdrop.dart';
import 'package:filmbuster/presentation/features/player/widgets/player_commands.dart';
import 'package:filmbuster/presentation/features/player/widgets/player_error_panel.dart';
import 'package:filmbuster/presentation/features/player/widgets/player_video_surface.dart';
import 'package:filmbuster/presentation/theme/app_theme.dart';
import 'package:filmbuster/presentation/widgets/feedback/app_loading_indicator.dart';
import 'package:filmbuster/presentation/widgets/media_image.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/app.dart';
import '../../../support/fake_playback_engine.dart';
import '../../../support/inter.dart';
import '../../../support/opacity.dart';
import '../../../support/player_overlay_harness.dart';
import '../../../support/test_view.dart';

class _MockPlayerBloc extends MockBloc<PlayerEvent, PlayerState>
    implements PlayerBloc {}

const _loading = PlayerState(movieTitle: 'Sintel');
const _playing = PlayerState(
  loading: false,
  playback: samplePlayback,
  movieTitle: 'Sintel',
  currentSource: PlayerSource(
    url: 'https://example.org/sintel-818.mp4',
    label: '818p',
  ),
);

const _sintel = TmdbMovie(
  id: 1,
  title: 'Sintel',
  posterPath: 'asset:assets/demo/images/sintel-poster.webp',
  backdropPath: 'asset:assets/demo/images/sintel-backdrop.webp',
);

const _phonesAndTablets = TargetPlatformVariant({
  TargetPlatform.iOS,
  TargetPlatform.android,
});

/// Opens the player in [state] over the page it is started from, as the
/// router does; it then goes through [later] in order.
Future<void> _pump(
  WidgetTester tester,
  PlayerState state, {
  Size window = const Size(390, 844),
  List<PlayerState> later = const [],
  TmdbMovie? movie,
  PlayerCommands? commands,
}) async {
  useViewSize(tester, window);
  final bloc = _MockPlayerBloc();
  whenListen(bloc, Stream.fromIterable(later), initialState: state);
  final video = SilentVideoController();

  await tester.pumpWidget(inApp(const SizedBox.shrink()));
  unawaited(
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .push(
          PageRouteBuilder<void>(
            transitionDuration: Duration.zero,
            pageBuilder: (_, _, _) => BlocProvider<PlayerBloc>.value(
              value: bloc,
              child: PlayerLayout(
                commands: commands ?? CallbackPlayerCommands(),
                movie: movie,
                videoController: () => video,
              ),
            ),
          ),
        ),
  );
  await tester.pump();
  await waitForControls(tester);
}

void main() {
  setUpAll(loadInter);

  testWidgets('keeps PlayerVideoSurface mounted across loading, curtain, and '
      'playback', (tester) async {
    final controller = StreamController<PlayerState>.broadcast();
    addTearDown(controller.close);
    final loadingWithSource = _loading.copyWith(
      currentSource: _playing.currentSource,
    );
    useViewSize(tester, const Size(390, 844));
    final bloc = _MockPlayerBloc();
    whenListen(bloc, controller.stream, initialState: loadingWithSource);
    final video = SilentVideoController();

    await tester.pumpWidget(inApp(const SizedBox.shrink()));
    unawaited(
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .push(
            PageRouteBuilder<void>(
              transitionDuration: Duration.zero,
              pageBuilder: (_, _, _) => BlocProvider<PlayerBloc>.value(
                value: bloc,
                child: PlayerLayout(
                  commands: CallbackPlayerCommands(),
                  movie: _sintel,
                  videoController: () => video,
                ),
              ),
            ),
          ),
    );
    await tester.pump();
    final loadingElement = tester.element(find.byType(PlayerVideoSurface));

    controller.add(_playing);
    await tester.pump();
    await tester.pump(AppDurations.fast);
    final curtainElement = tester.element(find.byType(PlayerVideoSurface));
    expect(identical(curtainElement, loadingElement), isTrue);

    await tester.pump(AppDurations.curtainFade);
    await tester.pump();
    final playingElement = tester.element(find.byType(PlayerVideoSurface));
    expect(identical(playingElement, loadingElement), isTrue);

    await unmountApp(tester);
  });

  testWidgets('while the film loads, it says so and offers the way back', (
    tester,
  ) async {
    await _pump(tester, _loading);

    expect(find.text('Loading the film'), findsOneWidget);
    expect(find.text('Sintel'), findsOneWidget);
    expect(playerButton('Back'), findsOneWidget);
    expect(find.byType(PlayerControls), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('a wait for the server is named while the film loads', (
    tester,
  ) async {
    await _pump(tester, _loading.copyWith(waiting: PlayerWait.fileReady));

    expect(find.text('Getting the file ready…'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('a film that cannot play says why and offers the way back', (
    tester,
  ) async {
    await _pump(
      tester,
      _loading.copyWith(
        loading: false,
        failure: const PlaybackFailure(PlaybackProblem.neverStarted),
      ),
    );

    expect(find.byType(PlaybackErrorView), findsOneWidget);
    expect(
      find.text('This source never started playing. Try another one.'),
      findsOneWidget,
    );
    expect(playerButton('Back'), findsOneWidget);
    await unmountApp(tester);
  });

  for (final window in const [
    Size(390, 844),
    Size(360, 640),
    Size(844, 390),
    Size(768, 1024),
    Size(1440, 900),
  ]) {
    testWidgets('at ${window.width.toInt()}x${window.height.toInt()} the video '
        'fills its frame, and the window once zoomed', (tester) async {
      await _pump(tester, _playing, window: window);
      expect(
        tester.getRect(find.byType(PlayerVideoSurface)),
        PlayerStage.fit(window).videoFrame,
      );
      expect(find.byType(BufferingIndicator), findsNothing);
      await unmountApp(tester);

      await _pump(tester, _playing.copyWith(fillsScreen: true), window: window);
      expect(
        tester.getRect(find.byType(PlayerVideoSurface)),
        Offset.zero & window,
      );
      await unmountApp(tester);
    });
  }

  testWidgets('buffering shows in the middle of the video and leaves the '
      'controls in reach', (tester) async {
    await _pump(
      tester,
      _playing.copyWith(isSeekBuffering: true),
      window: const Size(1440, 900),
    );

    expect(find.text('Buffering…'), findsOneWidget);
    expect(
      tester.getCenter(find.byType(AppLoadingIndicator)),
      within(distance: 5, from: const Offset(720, 450)),
    );
    expect(playerButton('Fullscreen').hitTestable(), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('a notice shows above the controls, and again when repeated', (
    tester,
  ) async {
    const text = 'Couldn’t switch. Playing 818p';
    final first = _playing.copyWith(notice: PlayerNotice.previousQualityKept);
    await _pump(tester, _playing, later: [first]);
    expect(find.text(text), findsOneWidget);
    expect(
      tester.getRect(find.byType(PlayerErrorPanel)).bottom,
      lessThan(tester.getRect(find.byType(PlayerPreferences)).top),
    );
    await unmountApp(tester);

    await _pump(
      tester,
      first,
      later: [first.copyWith(notice: PlayerNotice.previousQualityKept)],
    );
    expect(find.text(text), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('while the film buffers, a phone hides the transport and its '
      'pause button does nothing', (tester) async {
    await _pump(tester, _playing.copyWith(isSeekBuffering: true));
    await tester.pump(AppDurations.slow);

    final transport = find.byType(PlayerTransport);
    expect(paintedOpacityOf(tester, transport), 0);
    expect(transport.hitTestable(), findsNothing);
    await unmountApp(tester);
  });

  group('the page around the video', () {
    final backdrop = find.byType(PlayerBackdrop);
    final pictures = find.descendant(
      of: backdrop,
      matching: find.byType(MediaImage),
    );

    testWidgets('reflects the still of the film on an upright phone', (
      tester,
    ) async {
      await _pump(tester, _playing, movie: _sintel);

      expect(
        tester.widgetList<MediaImage>(pictures).map((image) => image.path),
        contains(_sintel.backdropPath),
      );
      await unmountApp(tester);
    });

    testWidgets('does without a picture when none is known', (tester) async {
      await _pump(tester, _playing);

      expect(backdrop, findsOneWidget);
      expect(pictures, findsNothing);
      await unmountApp(tester);
    });

    testWidgets('is absent where the video fills the window', (tester) async {
      await _pump(tester, _playing.copyWith(fillsScreen: true));
      expect(backdrop, findsNothing);
      await unmountApp(tester);

      for (final window in const [Size(844, 390), Size(1440, 900)]) {
        await _pump(tester, _playing, movie: _sintel, window: window);
        expect(backdrop, findsNothing, reason: '$window');
        await unmountApp(tester);
      }
    });
  });

  testWidgets('progress alone does not show an old notice again', (
    tester,
  ) async {
    final noticed = _playing.copyWith(notice: PlayerNotice.sourceStopped);
    await _pump(
      tester,
      noticed,
      later: [
        noticed.copyWith(
          playback: samplePlayback.copyWith(
            position: const Duration(minutes: 1),
          ),
        ),
      ],
    );

    expect(
      find.text('This source stopped responding. Try another one.'),
      findsNothing,
    );
    await unmountApp(tester);
  });

  group('the fullscreen control', () {
    for (final (window, name) in const [
      (Size(844, 390), 'phone on its side'),
      (Size(768, 1024), 'upright tablet'),
      (Size(1180, 820), 'tablet on its side'),
    ]) {
      testWidgets('zooms the video on a $name and back', (tester) async {
        final sent = <String>[];
        final commands = CallbackPlayerCommands(
          onFillsScreen: (fills) => sent.add('fills $fills'),
          onToggleFullscreen: () => sent.add('fullscreen'),
        );
        await _pump(tester, _playing, window: window, commands: commands);
        await tester.tap(playerButton('Fullscreen'));
        await unmountApp(tester);

        await _pump(
          tester,
          _playing.copyWith(fillsScreen: true),
          window: window,
          commands: commands,
        );
        await tester.tap(playerButton('Exit fullscreen'));
        await unmountApp(tester);

        expect(sent, ['fills true', 'fills false']);
      }, variant: _phonesAndTablets);
    }

    testWidgets('drops a zoom that the phone was turned upright with', (
      tester,
    ) async {
      final sent = <String>[];
      await _pump(
        tester,
        _playing.copyWith(fillsScreen: true),
        commands: CallbackPlayerCommands(
          onFillsScreen: (fills) => sent.add('fills $fills'),
          onToggleFullscreen: () => sent.add('fullscreen'),
        ),
      );

      await tester.tap(playerButton('Exit fullscreen'));

      expect(sent, ['fills false']);
      await unmountApp(tester);
    }, variant: _phonesAndTablets);

    testWidgets('leaves fullscreen before it drops the zoom', (tester) async {
      final sent = <String>[];
      await _pump(
        tester,
        _playing.copyWith(isFullscreen: true, fillsScreen: true),
        window: const Size(844, 390),
        commands: CallbackPlayerCommands(
          onFillsScreen: (fills) => sent.add('fills $fills'),
          onToggleFullscreen: () => sent.add('fullscreen'),
        ),
      );

      await tester.tap(playerButton('Exit fullscreen'));

      expect(sent, ['fullscreen']);
      await unmountApp(tester);
    }, variant: _phonesAndTablets);

    testWidgets('turns an upright phone, and back once it lies on its side', (
      tester,
    ) async {
      var toggles = 0;
      final commands = CallbackPlayerCommands(
        onToggleFullscreen: () => toggles++,
      );
      await _pump(tester, _playing, commands: commands);
      await tester.tap(playerButton('Fullscreen'));
      expect(toggles, 1);
      await unmountApp(tester);

      await _pump(
        tester,
        _playing.copyWith(isFullscreen: true),
        window: const Size(844, 390),
        commands: commands,
      );
      await tester.tap(playerButton('Exit fullscreen'));
      expect(toggles, 2);
      await unmountApp(tester);
    }, variant: _phonesAndTablets);
  });

  group('VR', () {
    testWidgets('is offered on phones and tablets', (tester) async {
      await _pump(tester, _playing);

      expect(playerButton('VR'), findsOneWidget);
      await unmountApp(tester);
    }, variant: _phonesAndTablets);

    testWidgets(
      'is not offered on desktops',
      (tester) async {
        await _pump(tester, _playing, window: const Size(1440, 900));

        expect(playerButton('VR'), findsNothing);
        expect(playerButton('Fullscreen'), findsOneWidget);
        await unmountApp(tester);
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.macOS,
        TargetPlatform.windows,
        TargetPlatform.linux,
      }),
    );
  });

  for (final (platform, offered) in const [
    (TargetPlatform.android, true),
    (TargetPlatform.iOS, false),
    (TargetPlatform.macOS, false),
  ]) {
    testWidgets('picture in picture is ${offered ? '' : 'not '}offered on '
        '${platform.name}', (tester) async {
      await _pump(tester, _playing);

      expect(
        playerButton('Picture in picture'),
        offered ? findsOneWidget : findsNothing,
      );
      await unmountApp(tester);
    }, variant: TargetPlatformVariant.only(platform));
  }
}
