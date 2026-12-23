import 'package:filmbuster/presentation/features/about/bloc/about_cubit.dart';
import 'package:filmbuster/presentation/features/about/layouts/about_layout.dart';
import 'package:filmbuster/presentation/features/about/widgets/about_banner.dart';
import 'package:filmbuster/presentation/features/about/widgets/app_log_export.dart';
import 'package:filmbuster/presentation/features/about/widgets/open_movie_credit.dart';
import 'package:filmbuster/presentation/features/about/widgets/poster_collage.dart';
import 'package:filmbuster/presentation/theme/app_theme.dart';
import 'package:filmbuster/presentation/widgets/app_logo.dart';
import 'package:filmbuster/presentation/widgets/attribution/attribution_section.dart';
import 'package:filmbuster/presentation/widgets/attribution/tmdb_attribution.dart';
import 'package:filmbuster/presentation/widgets/media_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../support/app.dart';
import '../../../support/disk_assets.dart';
import '../../../support/inter.dart';
import '../../../support/mocks.dart';
import '../../../support/test_view.dart';

void main() {
  testWidgets('offers to copy the app log under Diagnostics', (tester) async {
    final repository = MockOpenMovieRepository();
    when(repository.getAll).thenAnswer((_) async => []);
    final cubit = AboutCubit(repository);
    addTearDown(cubit.close);
    await cubit.load();

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: BlocProvider.value(value: cubit, child: const AboutLayout()),
      ),
    );
    await tester.scrollUntilVisible(find.byType(AppLogExport), 200);

    final diagnostics = find.ancestor(
      of: find.text('Diagnostics'),
      matching: find.byType(AttributionSection),
    );
    final copyLog = find.descendant(
      of: diagnostics,
      matching: find.text('Copy app log'),
    );
    expect(copyLog, findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Diagnostics')).dy,
      lessThan(tester.getTopLeft(copyLog).dy),
    );
    await unmountApp(tester);
  });

  testWidgets('names the version of the running build', (tester) async {
    PackageInfo.setMockInitialValues(
      appName: 'Filmbuster',
      packageName: 'dev.devlet.filmbuster',
      version: '2.3.4',
      buildNumber: '56',
      buildSignature: '',
    );
    final repository = MockOpenMovieRepository();
    when(repository.getAll).thenAnswer((_) async => []);
    final cubit = AboutCubit(repository);
    addTearDown(cubit.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: BlocProvider.value(value: cubit, child: const AboutLayout()),
      ),
    );
    await tester.scrollUntilVisible(find.byType(AppLogExport), 200);
    await tester.pump();

    expect(find.text('Version 2.3.4 (56)'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('shows the Server section with Change server action in Cinema '
      'mode', (tester) async {
    final repository = MockOpenMovieRepository();
    when(repository.getAll).thenAnswer((_) async => []);
    final cubit = AboutCubit(repository);
    addTearDown(cubit.close);
    await cubit.load();
    var changeTapped = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: BlocProvider.value(
          value: cubit,
          child: AboutLayout(
            serverInfo: AboutServerInfo(
              address: Uri.parse('https://media.home.arpa'),
              isConnected: true,
              featuresSummary: 'Open movies · Library',
              canChangeServer: true,
              onChangeServer: () => changeTapped++,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Server'), findsOneWidget);
    expect(find.text('https://media.home.arpa'), findsOneWidget);
    expect(find.text('Connected · Open movies · Library'), findsOneWidget);
    await tester.tap(find.text('Change server'));
    expect(changeTapped, 1);
    await unmountApp(tester);
  });

  group('with the open movies', () {
    setUpAll(loadInter);

    final movies = bundledCatalogContents().openMovies.values.toList();

    Future<void> pumpAbout(WidgetTester tester, Size window) async {
      useViewSize(tester, window);
      final repository = MockOpenMovieRepository();
      when(repository.getAll).thenAnswer((_) async => movies);
      final cubit = AboutCubit(repository);
      addTearDown(cubit.close);
      await cubit.load();
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: BlocProvider.value(value: cubit, child: const AboutLayout()),
        ),
      );
    }

    for (final (window, banner) in [
      (const Size(390, 844), const Rect.fromLTWH(20, 120, 350, 114)),
      (const Size(1440, 900), const Rect.fromLTWH(128, 120, 830, 168)),
    ]) {
      testWidgets('opens with the banner at ${window.width.toInt()} dp', (
        tester,
      ) async {
        await pumpAbout(tester, window);

        expect(tester.getRect(find.byType(AboutBanner)), banner);
        await unmountApp(tester);
      });
    }

    testWidgets('shows posters beside the text where the window has room', (
      tester,
    ) async {
      await pumpAbout(tester, const Size(1440, 900));

      final collage = find.byType(PosterCollage);
      expect(tester.getRect(collage), const Rect.fromLTWH(1000, 180, 354, 350));
      expect(
        find.descendant(of: collage, matching: find.byType(MediaImage)),
        findsNWidgets(movies.length),
      );
      await unmountApp(tester);
    });

    for (final width in [390.0, 768.0, 1000.0, 1280.0, 1401.0]) {
      testWidgets('leaves the posters out at ${width.toInt()} dp', (
        tester,
      ) async {
        await pumpAbout(tester, Size(width, 900));

        expect(find.byType(PosterCollage), findsNothing);
        await unmountApp(tester);
      });
    }

    testWidgets('scrolls when dragged over the posters', (tester) async {
      await pumpAbout(tester, const Size(1440, 900));
      final before = tester.getTopLeft(find.byType(AboutBanner)).dy;

      await tester.dragFrom(
        tester.getCenter(find.byType(PosterCollage)),
        const Offset(0, -60),
      );
      await tester.pump();

      expect(tester.getTopLeft(find.byType(AboutBanner)).dy, lessThan(before));
      await unmountApp(tester);
    });

    testWidgets('keeps the TMDB logo smaller than its own', (tester) async {
      await pumpAbout(tester, const Size(390, 844));

      final own = tester.getSize(find.byType(AppLogo));
      final tmdb = tester.getSize(
        find.descendant(
          of: find.byType(TmdbAttribution),
          matching: find.byType(SvgPicture),
        ),
      );
      expect(tmdb.width, lessThan(own.width));
      expect(tmdb.height, lessThan(own.height));
      await unmountApp(tester);
    });

    testWidgets('credits every film in full under its still', (tester) async {
      await pumpAbout(tester, const Size(390, 844));

      for (final movie in movies) {
        final credit = find.byWidgetPredicate(
          (widget) => widget is OpenMovieCredit && widget.movie == movie,
        );
        await tester.scrollUntilVisible(
          find.descendant(of: credit, matching: find.text(movie.attribution)),
          120,
          scrollable: find.byType(Scrollable).first,
        );
        expect(
          find.descendant(
            of: credit,
            matching: find.text('${movie.title}   ·   ${movie.year}'),
          ),
          findsOneWidget,
        );
        final still = tester.widget<MediaImage>(
          find.descendant(of: credit, matching: find.byType(MediaImage)),
        );
        expect(still.path, movie.stillPath);
      }
      await unmountApp(tester);
    });

    testWidgets('fits a narrow phone at double text size', (tester) async {
      useTextScale(tester, 2);
      await pumpAbout(tester, compactPhone);

      await tester.scrollUntilVisible(find.byType(AppLogExport), 300);

      expect(tester.takeException(), isNull);
      await unmountApp(tester);
    });
  });
}
