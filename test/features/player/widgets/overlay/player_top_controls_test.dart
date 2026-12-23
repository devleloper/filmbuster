import 'package:filmbuster/domain/models/tmdb_movie.dart';
import 'package:filmbuster/presentation/features/player/widgets/overlay/player_stage.dart';
import 'package:filmbuster/presentation/features/player/widgets/overlay/player_top_controls.dart';
import 'package:filmbuster/presentation/widgets/app_logo.dart';
import 'package:filmbuster/presentation/widgets/media_image.dart';
import 'package:filmbuster/presentation/widgets/meta_line.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../support/app.dart';
import '../../../../support/inter.dart';
import '../../../../support/player_overlay_harness.dart';
import '../../../../support/tap_area.dart';
import '../../../../support/test_view.dart';

const _longTitle =
    'The Very Long and Winding Story of a Large Rabbit and Three Small Rodents';

Future<void> _pump(
  WidgetTester tester, {
  Size window = const Size(844, 390),
  EdgeInsets safeArea = EdgeInsets.zero,
  String title = 'Big Buck Bunny',
  VoidCallback? onBack,
  VoidCallback? onEnterVr,
  TmdbMovie? movie,
}) {
  useViewSize(tester, window);
  return tester.pumpWidget(
    inApp(
      Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(padding: safeArea),
          child: Align(
            alignment: Alignment.topCenter,
            child: PlayerTopControls(
              title: title,
              movie: movie,
              onBack: onBack ?? () {},
              onEnterVr: onEnterVr,
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(loadInter);

  testWidgets('shows the title next to a full-size way back', (tester) async {
    var backs = 0;
    await _pump(tester, onBack: () => backs++);

    expect(find.text('Big Buck Bunny'), findsOneWidget);
    await expectWholeNodeTappable(tester, 'Back', () => backs);
  });

  testWidgets('offers VR only where it can be entered', (tester) async {
    await _pump(tester);
    expect(playerButton('VR'), findsNothing);

    var entries = 0;
    await _pump(tester, onEnterVr: () => entries++);
    await expectWholeNodeTappable(tester, 'VR', () => entries);
  });

  for (final window in const [Size(390, 844), Size(360, 640)]) {
    testWidgets('sits above the video on an upright ${window.width.toInt()} dp '
        'phone', (tester) async {
      await _pump(tester, window: window);

      expect(
        tester.getRect(playerButton('Back')).bottom,
        lessThanOrEqualTo(PlayerStage.fit(window).videoFrame.top),
      );
    });
  }

  group('what is known about the film', () {
    const film = TmdbMovie(
      id: 1,
      title: 'Big Buck Bunny',
      releaseDate: '2008-04-10',
      genres: ['Animation'],
      posterPath: '/bunny.jpg',
    );
    final poster = find.byType(MediaImage);
    final facts = find.textContaining('2008');

    testWidgets('an upright phone shows the year, the genre and the poster', (
      tester,
    ) async {
      await _pump(tester, window: const Size(390, 844), movie: film);

      expect(facts, findsOneWidget);
      expect(find.textContaining('Animation'), findsOneWidget);
      expect(poster, findsOneWidget);
      expect(find.byType(AppLogo), findsNothing);
    });

    testWidgets('a wide window shows the logo instead of the poster', (
      tester,
    ) async {
      await _pump(tester, window: const Size(1440, 900), movie: film);

      expect(facts, findsOneWidget);
      expect(find.byType(AppLogo), findsOneWidget);
      expect(poster, findsNothing);
    });

    testWidgets('a phone on its side keeps to the title', (tester) async {
      await _pump(tester, movie: film);

      expect(find.text('Big Buck Bunny'), findsOneWidget);
      expect(facts, findsNothing);
      expect(poster, findsNothing);
      expect(find.byType(AppLogo), findsNothing);
    });

    testWidgets('nothing takes the place of what is unknown', (tester) async {
      await _pump(tester, window: const Size(390, 844));

      expect(find.byType(MetaLine), findsNothing);
      expect(poster, findsNothing);
    });
  });

  testWidgets('stays clear of a notch', (tester) async {
    const safeArea = EdgeInsets.fromLTRB(59, 24, 59, 0);
    await _pump(tester, safeArea: safeArea, onEnterVr: () {});

    final back = tester.getRect(playerButton('Back'));
    expect(back.left, greaterThanOrEqualTo(safeArea.left));
    expect(back.top, greaterThanOrEqualTo(safeArea.top));
    expect(
      tester.getRect(playerButton('VR')).right,
      lessThanOrEqualTo(844 - safeArea.right),
    );
  });

  testWidgets('a long title gives way to the buttons at double text size', (
    tester,
  ) async {
    useTextScale(tester, 2);
    await _pump(
      tester,
      window: compactPhone,
      title: _longTitle,
      onEnterVr: () {},
    );

    expect(tester.takeException(), isNull);
    final title = tester.getRect(find.text(_longTitle));
    expect(title.overlaps(tester.getRect(playerButton('Back'))), isFalse);
    expect(title.overlaps(tester.getRect(playerButton('VR'))), isFalse);
  });

  testWidgets('stays clear of macOS window buttons in wide mode', (
    tester,
  ) async {
    const macTitleBar = EdgeInsets.only(top: 38);
    await _pump(
      tester,
      window: const Size(1440, 810),
      safeArea: macTitleBar,
      title: 'Spider-Man: Brand New Day',
    );

    final back = tester.getRect(playerButton('Back'));
    expect(back.top, greaterThanOrEqualTo(macTitleBar.top + 8));
    expect(back.left, lessThanOrEqualTo(24));
  });
}
