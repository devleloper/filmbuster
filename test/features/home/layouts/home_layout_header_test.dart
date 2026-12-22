import 'package:filmbuster/core/utils/responsive.dart';
import 'package:filmbuster/domain/models/tmdb_movie.dart';
import 'package:filmbuster/presentation/features/home/bloc/home_cubit.dart';
import 'package:filmbuster/presentation/features/home/layouts/home_layout.dart';
import 'package:filmbuster/presentation/features/home/widgets/showcase_texts.dart';
import 'package:filmbuster/presentation/theme/header_logo_layout.dart';
import 'package:filmbuster/presentation/widgets/app_logo.dart';
import 'package:filmbuster/presentation/widgets/app_mode_switch.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/app.dart';
import '../../../support/inter.dart';
import '../../../support/mocks.dart';
import '../../../support/test_view.dart';
import '../../../support/text_layout.dart';

Future<void> _pump(
  WidgetTester tester, {
  required double width,
  required double textScale,
  bool isDemo = true,
  List<TmdbMovie>? films,
}) async {
  useViewSize(tester, Size(width, 874));
  useTextScale(tester, textScale);

  final repository = MockMovieRepository();
  final cubit = HomeCubit(repository);
  addTearDown(cubit.close);
  if (films != null) {
    repository.stubCatalogues(films);
    await cubit.load();
  }

  await tester.pumpWidget(
    afterSplash(
      BlocProvider.value(
        value: cubit,
        child: HomeLayout(isDemo: isDemo, refresh: HomeRefresh.pull),
      ),
    ),
  );
  await tester.pump();
}

final _films = Fixtures.movies(3);

void main() {
  setUpAll(loadInter);

  for (final width in [360.0, 402.0, 440.0]) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('${width.toInt()} dp, text scale $scale: mode switch on one '
          'line, About on screen', (tester) async {
        await _pump(tester, width: width, textScale: scale);

        expect(tester.takeException(), isNull);

        for (final label in ['Demo', 'Cinema']) {
          final text = tester.renderObject<RenderParagraph>(
            find.descendant(
              of: find.byType(AppModeSwitch),
              matching: find.text(label),
            ),
          );
          expect(text.didExceedMaxLines, isFalse);
          expectOneLine(text, textScale: scale);
        }

        final logo = tester.getRect(find.byType(AppLogo));
        final modeSwitch = tester.getRect(find.byType(AppModeSwitch));
        expect(logo.overlaps(modeSwitch), isFalse);
        expect(modeSwitch.right, lessThanOrEqualTo(width));

        for (final label in ['Refresh catalogue', 'About']) {
          final button = tester.getRect(find.bySemanticsLabel(label));
          expect(button.right, lessThanOrEqualTo(width));
          expect(button.width, greaterThanOrEqualTo(48));
          expect(button.height, greaterThanOrEqualTo(48));
          expect(button.overlaps(logo), isFalse);
          expect(button.overlaps(modeSwitch), isFalse);
        }
      });
    }
  }

  for (final width in [360.0, 402.0]) {
    testWidgets('a ${width.toInt()} dp phone puts the mode switch at the right '
        'edge beside the logo', (tester) async {
      await _pump(tester, width: width, textScale: 1);

      final logo = tester.getRect(find.byType(AppLogo));
      final modeSwitch = tester.getRect(find.byType(AppModeSwitch));
      expect(modeSwitch.left, greaterThan(logo.right));
      expect(modeSwitch.center.dy, closeTo(logo.center.dy, 4));
      expect(modeSwitch.right, closeTo(width - 18, 0.01));
    });
  }

  testWidgets('large text puts the mode switch under the logo', (tester) async {
    await _pump(tester, width: 360, textScale: 2);

    final logo = tester.getRect(find.byType(AppLogo));
    final modeSwitch = tester.getRect(find.byType(AppModeSwitch));
    expect(modeSwitch.top, greaterThanOrEqualTo(logo.bottom));
    expect(modeSwitch.left, logo.left);
  });

  for (final width in [650.0, 1000.0]) {
    testWidgets('a ${width.toInt()} dp window puts the mode switch beside the '
        'logo', (tester) async {
      await _pump(tester, width: width, textScale: 1);

      final logo = tester.getRect(find.byType(AppLogo));
      final modeSwitch = tester.getRect(find.byType(AppModeSwitch));
      expect(modeSwitch.left, greaterThan(logo.right));
      expect(modeSwitch.center.dy, closeTo(logo.center.dy, 4));
    });
  }

  for (final width in [320.0, 360.0, 650.0, 800.0, 1000.0]) {
    testWidgets('${width.toInt()} dp, text scale 2.0: the film leaves the mode '
        'switch uncovered', (tester) async {
      await _pump(tester, width: width, textScale: 2, films: _films);

      expect(tester.takeException(), isNull);
      expect(
        tester.getRect(find.byType(AppModeSwitch)).bottom,
        lessThanOrEqualTo(tester.getRect(find.byType(ShowcaseTexts)).top),
      );
      await unmountApp(tester);
    });
  }

  testWidgets('the header scrolls away with the page', (tester) async {
    await _pump(tester, width: 402, textScale: 1, films: _films);
    await tester.pump(const Duration(seconds: 1));
    double topOf(Finder finder) => tester.getTopLeft(finder).dy;
    final shelf = find.text('Open movies');
    final logo = find.byType(AppLogo);
    final shelfTop = topOf(shelf);
    final logoTop = topOf(logo);

    await tester.drag(shelf, const Offset(0, -200));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(topOf(shelf), lessThan(shelfTop));
    expect(
      topOf(logo) - logoTop,
      moreOrLessEquals(topOf(shelf) - shelfTop, epsilon: 0.01),
    );
    await unmountApp(tester);
  });

  // The splash animation ends with the logo at HeaderLogoLayout and then
  // hands it to the header; any other position makes the logo jump on every
  // cold start.
  for (final isDemo in [false, true]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('logo sits where the splash leaves it '
          '(${isDemo ? 'demo' : 'live'}, text scale $scale)', (tester) async {
        await _pump(tester, width: 402, textScale: scale, isDemo: isDemo);

        final layout = ResponsiveLayout.of(
          tester.element(find.byType(HomeLayout)),
        );
        expect(
          tester.getRect(find.byType(AppLogo)).topLeft,
          Offset(
            layout.stillMargin,
            layout.headerTop + HeaderLogoLayout.of(layout).top,
          ),
        );
      });
    }
  }
}
