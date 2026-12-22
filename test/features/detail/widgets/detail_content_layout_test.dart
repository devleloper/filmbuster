import 'package:filmbuster/domain/models/tmdb_credit_person.dart';
import 'package:filmbuster/domain/models/tmdb_movie.dart';
import 'package:filmbuster/domain/models/tmdb_movie_details.dart';
import 'package:filmbuster/domain/models/tmdb_trailer.dart';
import 'package:filmbuster/domain/models/watch_providers.dart';
import 'package:filmbuster/presentation/features/detail/bloc/detail_cubit.dart';
import 'package:filmbuster/presentation/features/detail/widgets/crew_section.dart';
import 'package:filmbuster/presentation/features/detail/widgets/detail_content.dart';
import 'package:filmbuster/presentation/widgets/app_buttons.dart';
import 'package:filmbuster/presentation/widgets/still/film_still.dart';
import 'package:filmbuster/presentation/widgets/still/still_picture.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/api_json.dart';
import '../../../support/app.dart';
import '../../../support/inter.dart';
import '../../../support/mocks.dart';
import '../../../support/test_view.dart';

final _backButton = find.byIcon(Icons.arrow_back);

const _detail = TmdbMovieDetails(
  id: 1,
  title: 'Sintel',
  studio: 'Blender Studio',
  overview:
      'A lonely young woman, Sintel, helps and befriends a dragon, whom she '
      'calls Scales. But when he is kidnapped by an adult dragon, Sintel '
      'decides to embark on a dangerous quest to find her lost friend.',
  releaseDate: '2010-09-30',
  runtime: 15,
  voteAverage: 7.2,
  genres: ['Animation', 'Fantasy'],
  cast: [TmdbCreditPerson(id: 2, name: 'Halina Reijn', character: 'Sintel')],
  similar: [TmdbMovie(id: 3, title: 'Spring')],
);

final _longDetail = TmdbMovieDetails(
  id: 1,
  title: 'The Assassination of Jesse James by the Coward Robert Ford',
  studio: 'The Extraordinary Studio of Moving Pictures',
  overview: 'Jesse James plans his next great robbery. ' * 12,
  releaseDate: '2007-09-20',
  runtime: 160,
  voteAverage: 7,
  genres: const ['Science Fiction', 'Documentary', 'Adventure'],
  trailers: [TmdbTrailer.fromJson(trailerJson())],
  cast: const [
    TmdbCreditPerson(
      id: 2,
      name: 'Bartholomew Featherstonehaugh-Cholmondeley',
      character: 'The Second Narrator of the Story',
    ),
  ],
  similar: const [
    TmdbMovie(id: 3, title: 'The Extraordinary Adventures of Adele'),
  ],
);

final _sources = SourcesLoaded(
  playable: [
    Fixtures.source(),
    Fixtures.source(id: 'openmovies.sintel-1080p', quality: '1080p'),
  ],
);

final _providers = WatchProvidersLoaded(
  WatchProviderResult(
    tmdbId: 1,
    region: 'US',
    availableRegions: const ['US', 'DE'],
    link: Uri.parse('https://www.themoviedb.org/movie/1/watch?locale=US'),
    attribution: 'Availability data by JustWatch',
    stream: const [
      WatchProviderEntry(providerId: 8, name: 'The Extraordinary Streams'),
    ],
    rent: const [WatchProviderEntry(providerId: 11, name: 'RentBox')],
  ),
);

Future<void> _pumpDetail(
  WidgetTester tester, {
  required Size size,
  TmdbMovieDetails detail = _detail,
  SourcesStatus? sources,
  Duration? savedPosition = const Duration(minutes: 4),
  WatchProvidersStatus watchProviders = const WatchProvidersHidden(),
}) async {
  useViewSize(tester, size);
  await tester.pumpWidget(
    inApp(
      DetailContent(
        detail: detail,
        sources: sources ?? _sources,
        savedPosition: savedPosition,
        onResume: () {},
        onOtherSources: () {},
        onBack: () {},
        onPlay: () {},
        onRetrySources: () {},
        watchProviders: watchProviders,
      ),
    ),
  );
}

void main() {
  setUpAll(loadInter);

  testWidgets('Back stays in place while the page scrolls under it', (
    tester,
  ) async {
    await _pumpDetail(tester, size: referencePhone);
    final back = tester.getRect(_backButton);
    final still = tester.widget(find.byType(FilmStill));
    final crew = tester.widget(find.byType(CrewSection));

    await tester.drag(find.text('Sintel').first, const Offset(0, -300));
    await tester.pump();

    expect(tester.getTopLeft(find.byType(FilmStill)).dy, isNegative);
    expect(tester.getRect(_backButton), back);
    expect(_backButton.hitTestable(), findsOneWidget);
    expect(
      tester.widget(find.byType(FilmStill)),
      same(still),
      reason: 'the still was rebuilt while scrolling',
    );
    expect(
      tester.widget(find.byType(CrewSection)),
      same(crew),
      reason: 'the crew was rebuilt while scrolling',
    );
  });

  for (final (name, size) in [
    ('a phone', referencePhone),
    ('a phone on its side', const Size(874, 402)),
    ('a tablet', const Size(820, 1180)),
    ('a small desktop', const Size(1280, 720)),
    ('a desktop', const Size(1440, 900)),
  ]) {
    testWidgets('$name shows the title over the still, clear of Back', (
      tester,
    ) async {
      await _pumpDetail(tester, size: size);

      final title = tester.getRect(find.text('Sintel').first);
      expect(
        title.bottom,
        lessThan(tester.getRect(find.byType(FilmStill)).bottom),
      );
      expect(title.bottom, lessThan(size.height));
      expect(title.overlaps(tester.getRect(_backButton)), isFalse);
    });
  }

  for (final size in const [Size(650, 900), Size(768, 1024), Size(1000, 800)]) {
    testWidgets('the fade reaches the end of the synopsis at ${size.width}', (
      tester,
    ) async {
      await _pumpDetail(tester, size: size, detail: _longDetail);

      final still = tester.widget<StillPicture>(find.byType(StillPicture));
      expect(
        still.textEnd,
        greaterThanOrEqualTo(
          tester.getRect(find.text(_longDetail.overview!)).right,
        ),
      );
    });
  }

  for (final (name, size) in [
    ('a phone', const Size(390, 844)),
    ('a small desktop', const Size(1280, 720)),
    ('a desktop', const Size(1440, 900)),
  ]) {
    testWidgets('$name shows the way to play without scrolling', (
      tester,
    ) async {
      await _pumpDetail(tester, size: size);

      expect(
        tester.getRect(find.byType(PrimaryButton)).bottom,
        lessThanOrEqualTo(size.height),
      );
    });
  }

  for (final size in const [
    compactPhone,
    Size(360, 800),
    Size(390, 844),
    Size(768, 1024),
    Size(844, 390),
    Size(1280, 720),
    Size(1440, 900),
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('long texts fit a ${size.width.toInt()} dp wide window at '
          'text size $scale', (tester) async {
        useTextScale(tester, scale);

        await _pumpDetail(
          tester,
          size: size,
          detail: _longDetail,
          watchProviders: _providers,
        );
        expect(tester.takeException(), isNull);

        for (final button in find.byType(PrimaryButton).evaluate()) {
          final rect = tester.getRect(find.byWidget(button.widget));
          expect(rect.left, greaterThanOrEqualTo(0));
          expect(rect.right, lessThanOrEqualTo(size.width));
        }
        await tester.drag(
          find.byType(SingleChildScrollView).first,
          const Offset(0, -4000),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('a film of which only the title is known fits every window', (
    tester,
  ) async {
    for (final size in const [
      Size(360, 800),
      Size(768, 1024),
      Size(1440, 900),
    ]) {
      await _pumpDetail(
        tester,
        size: size,
        detail: Fixtures.movieDetails,
        sources: const SourcesLoaded(),
        savedPosition: null,
      );

      expect(tester.takeException(), isNull, reason: '$size');
      expect(find.text('No poster'), findsOneWidget, reason: '$size');
      expect(find.text('No description.'), findsOneWidget, reason: '$size');
      expect(find.byType(PrimaryButton), findsNothing, reason: '$size');
    }
  });

  testWidgets('the overview keeps a readable line length on wide screens', (
    tester,
  ) async {
    await _pumpDetail(tester, size: const Size(1366, 1024));

    expect(
      tester.getSize(find.text(_detail.overview!)).width,
      lessThanOrEqualTo(720),
    );
  });
}
