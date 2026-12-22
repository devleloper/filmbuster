import 'package:filmbuster/core/error/app_failure.dart';
import 'package:filmbuster/presentation/features/detail/bloc/detail_cubit.dart';
import 'package:filmbuster/presentation/features/detail/widgets/play_section.dart';
import 'package:filmbuster/presentation/widgets/app_buttons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/app.dart';
import '../../../support/focus.dart';
import '../../../support/inter.dart';
import '../../../support/mocks.dart';
import '../../../support/test_view.dart';

const _desktop = Size(1280, 800);

final _oneSource = SourcesLoaded(playable: [Fixtures.source()]);
final _twoSources = SourcesLoaded(
  playable: [
    Fixtures.source(),
    Fixtures.source(id: 'openmovies.dune-1080p', quality: '1080p'),
  ],
);

Widget _section(
  SourcesStatus sources, {
  Duration? savedPosition,
  VoidCallback? onPlay,
  VoidCallback? onResume,
  VoidCallback? onOtherSources,
  VoidCallback? onRetry,
}) => inApp(
  SingleChildScrollView(
    child: PlaySection(
      title: 'Dune',
      sources: sources,
      savedPosition: savedPosition,
      onPlay: onPlay ?? () {},
      onResume: onResume ?? () {},
      onOtherSources: onOtherSources ?? () {},
      onRetry: onRetry ?? () {},
    ),
  ),
);

void main() {
  setUpAll(loadInter);

  testWidgets('Play waits, visibly, until the sources are known', (
    tester,
  ) async {
    var played = 0;
    await tester.pumpWidget(
      _section(const SourcesLoading(), onPlay: () => played++),
    );

    await tester.tap(find.text('Play'));

    expect(played, 0);
    expect(find.bySemanticsLabel(RegExp('Loading')), findsOneWidget);
  });

  testWidgets('a film without sources says that there is nothing to play', (
    tester,
  ) async {
    await tester.pumpWidget(_section(const SourcesLoaded()));

    expect(
      find.text('There is nothing to play for this film yet.'),
      findsOneWidget,
    );
    expect(find.text('Play'), findsNothing);
    expect(find.text('Retry'), findsNothing);
  });

  for (final (reason, sources) in [
    ('a failure', const SourcesFailed(NetworkFailure())),
    ('an empty partial answer', const SourcesLoaded(partial: true)),
  ]) {
    testWidgets('$reason offers Retry', (tester) async {
      var retried = 0;
      await tester.pumpWidget(_section(sources, onRetry: () => retried++));

      expect(find.text('Sources are unavailable.'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Retry loading sources'));

      expect(retried, 1);
    });
  }

  testWidgets('Play names the film for screen readers', (tester) async {
    await tester.pumpWidget(_section(_oneSource));

    expect(
      tester.getSemantics(find.bySemanticsLabel('Play, Dune')),
      isSemantics(isButton: true, hasTapAction: true),
    );
    expect(find.text('Other sources'), findsNothing);
  });

  for (final (input, mode, startsOnPlay) in [
    ('a remote', NavigationMode.directional, true),
    ('touch or a mouse', NavigationMode.traditional, false),
  ]) {
    testWidgets(
      'with $input the page ${startsOnPlay ? 'starts' : 'does not start'} '
      'on Play',
      (tester) async {
        await tester.pumpWidget(
          Builder(
            builder: (context) => MediaQuery(
              data: MediaQueryData.fromView(
                View.of(context),
              ).copyWith(navigationMode: mode),
              child: _section(_oneSource),
            ),
          ),
        );
        await tester.pump();

        expect(focusIsIn(find.byType(PrimaryButton)), startsOnPlay);
      },
    );
  }

  testWidgets('a second source adds the way to choose one', (tester) async {
    var asked = 0;
    await tester.pumpWidget(
      _section(_twoSources, onOtherSources: () => asked++),
    );

    await tester.tap(find.text('Other sources'));

    expect(asked, 1);
  });

  testWidgets('a film left halfway resumes or starts over', (tester) async {
    final chosen = <String>[];
    await tester.pumpWidget(
      _section(
        _oneSource,
        savedPosition: const Duration(hours: 1, minutes: 4, seconds: 9),
        onResume: () => chosen.add('resume'),
        onPlay: () => chosen.add('start over'),
      ),
    );

    expect(find.text('Resume from 1:04:09'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Resume Dune from 1:04:09'));
    await tester.tap(find.bySemanticsLabel('Start Dune over'));

    expect(chosen, ['resume', 'start over']);
  });

  for (final (name, window) in [
    ('a phone', referencePhone),
    ('a desktop', _desktop),
  ]) {
    testWidgets('focus stays on Other sources when the film has been watched '
        'halfway meanwhile, on $name', (tester) async {
      useViewSize(tester, window);
      final chosen = <String>[];
      Widget section({Duration? savedPosition}) => _section(
        _twoSources,
        savedPosition: savedPosition,
        onPlay: () => chosen.add('play'),
        onOtherSources: () => chosen.add('other sources'),
      );
      await tester.pumpWidget(section());
      await pressTab(tester, 2);
      expect(
        focusIsIn(find.widgetWithText(SecondaryButton, 'Other sources')),
        isTrue,
      );

      await tester.pumpWidget(
        section(savedPosition: const Duration(minutes: 5)),
      );
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);

      expect(find.text('Start over'), findsOneWidget);
      expect(chosen, ['other sources']);
    });
  }

  testWidgets('focus stays on the main button when Play becomes Resume', (
    tester,
  ) async {
    await tester.pumpWidget(_section(_twoSources));
    await pressTab(tester);
    expect(focusIsIn(find.byType(PrimaryButton)), isTrue);

    await tester.pumpWidget(
      _section(_twoSources, savedPosition: const Duration(minutes: 5)),
    );
    await tester.pump();

    expect(find.text('Resume from 05:00'), findsOneWidget);
    expect(focusIsIn(find.byType(PrimaryButton)), isTrue);
  });

  testWidgets('buttons fill a phone and stand side by side on a desktop', (
    tester,
  ) async {
    final play = find.byType(PrimaryButton);
    final other = find.byType(SecondaryButton);

    useViewSize(tester, referencePhone);
    await tester.pumpWidget(_section(_twoSources));
    expect(tester.getSize(play).width, referencePhone.width);
    expect(
      tester.getTopLeft(other).dy,
      greaterThan(tester.getBottomLeft(play).dy),
    );

    useViewSize(tester, _desktop);
    await tester.pumpWidget(_section(_twoSources));
    expect(tester.getTopLeft(other).dy, tester.getTopLeft(play).dy);
  });

  for (final (name, sources) in [
    ('Resume, Start over and Other sources', _twoSources),
    ('the message and Retry', const SourcesFailed(NetworkFailure())),
  ]) {
    testWidgets('$name fit the narrowest phone at double text size', (
      tester,
    ) async {
      await expectFitsCompactPhoneAtDoubleText(
        tester,
        _section(
          sources,
          savedPosition: const Duration(hours: 1, minutes: 4, seconds: 9),
        ),
      );

      final buttons = find.byWidgetPredicate(
        (widget) => widget is PrimaryButton || widget is SecondaryButton,
      );
      for (final button in buttons.evaluate()) {
        expect(
          button.size!.height,
          greaterThanOrEqualTo(kMinInteractiveDimension),
        );
      }
    });
  }
}
