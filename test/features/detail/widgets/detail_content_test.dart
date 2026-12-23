import 'package:filmbuster/core/error/app_failure.dart';
import 'package:filmbuster/core/router/app_routes.dart';
import 'package:filmbuster/domain/models/tmdb_credit_person.dart';
import 'package:filmbuster/domain/models/tmdb_movie.dart';
import 'package:filmbuster/domain/models/tmdb_movie_details.dart';
import 'package:filmbuster/domain/models/tmdb_trailer.dart';
import 'package:filmbuster/presentation/features/detail/bloc/detail_cubit.dart';
import 'package:filmbuster/presentation/features/detail/widgets/detail_content.dart';
import 'package:filmbuster/presentation/widgets/app_buttons.dart';
import 'package:filmbuster/presentation/widgets/attribution/license_credit.dart';
import 'package:filmbuster/presentation/widgets/still/film_still.dart';
import 'package:filmbuster/presentation/widgets/still/still_picture.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../../support/api_json.dart';
import '../../../support/app.dart';
import '../../../support/disk_assets.dart';
import '../../../support/focus.dart';
import '../../../support/mocks.dart';
import '../../../support/recording_url_launcher.dart';
import '../../../support/test_view.dart';

const _editsNote = 'Poster and still cropped and resized.';

void main() {
  final source = Fixtures.source();
  final trailer = TmdbTrailer.fromJson(trailerJson());
  late RecordingUrlLauncher launcher;

  setUp(() => launcher = useRecordingUrlLauncher());

  Future<void> pump(
    WidgetTester tester, {
    required SourcesStatus sources,
    TmdbMovieDetails detail = Fixtures.movieDetails,
    VoidCallback? onBack,
    VoidCallback? onPlay,
    VoidCallback? onRetry,
  }) async {
    await tester.pumpWidget(
      inApp(
        DetailContent(
          detail: detail,
          sources: sources,
          onBack: onBack ?? () {},
          onPlay: onPlay ?? () {},
          onRetrySources: onRetry ?? () {},
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('Play and the license credit show for a playable source', (
    tester,
  ) async {
    var played = 0;
    await pump(
      tester,
      sources: SourcesLoaded(playable: [source]),
      onPlay: () => played++,
    );

    expect(find.text('Play'), findsOneWidget);
    expect(find.text('CC BY 3.0'), findsOneWidget);

    await tester.tap(find.text('Play'));
    expect(played, 1);

    final sourcePage = find.text('studio.example.org');
    await tester.ensureVisible(sourcePage);
    await tester.tap(sourcePage);
    await tester.pump();
    expect(launcher.launched, [source.sourcePageUrl]);
  });

  testWidgets('no credit shows while there is nothing to play', (tester) async {
    await pump(tester, sources: const SourcesLoading());
    expect(find.byType(LicenseCredit), findsNothing);

    await pump(tester, sources: const SourcesLoaded());
    expect(find.byType(LicenseCredit), findsNothing);
  });

  testWidgets('Retry asks for the sources again', (tester) async {
    var retried = 0;
    await pump(
      tester,
      sources: const SourcesFailed(NetworkFailure(message: 'offline')),
      onRetry: () => retried++,
    );

    await tester.tap(find.text('Retry'));

    expect(retried, 1);
  });

  testWidgets('Watch trailer opens the first trailer outside the app', (
    tester,
  ) async {
    await pump(
      tester,
      sources: const SourcesLoaded(),
      detail: TmdbMovieDetails(id: 1, title: 'Dune', trailers: [trailer]),
    );

    final link = find.text('Watch trailer');
    expect(link, findsOneWidget);
    await tester.tap(link);
    await tester.pump();
    expect(launcher.launched, [trailer.url]);
  });

  testWidgets('the trailer link names the film for screen readers', (
    tester,
  ) async {
    await pump(
      tester,
      sources: const SourcesLoaded(),
      detail: TmdbMovieDetails(id: 1, title: 'Dune', trailers: [trailer]),
    );

    expect(
      tester.getSemantics(find.bySemanticsLabel('Watch trailer, Dune')),
      isSemantics(isLink: true, hasTapAction: true),
    );
  });

  testWidgets('no trailer link without trailers', (tester) async {
    await pump(tester, sources: const SourcesLoaded());
    expect(find.text('Watch trailer'), findsNothing);
  });

  testWidgets('every catalogue film credits its licensor, license and edits', (
    tester,
  ) async {
    final catalog = bundledCatalogContents();
    expect(catalog.movies.values, isNotEmpty);
    for (final detail in catalog.movies.values) {
      final movie = catalog.openMovies[detail.id]!;
      await pump(
        tester,
        detail: detail,
        sources: SourcesLoaded(playable: catalog.sources[detail.id]!),
      );

      expect(find.text(movie.attribution), findsOneWidget, reason: movie.title);
      expect(
        find.text(movie.license.name),
        findsOneWidget,
        reason: movie.title,
      );
      expect(find.text(_editsNote), findsOneWidget, reason: movie.title);
    }
  });

  testWidgets('TMDB images carry no edits note', (tester) async {
    await pump(tester, sources: SourcesLoaded(playable: [source]));

    expect(find.text(_editsNote), findsNothing);
  });

  testWidgets('a film without a description says so', (tester) async {
    await pump(tester, sources: const SourcesLoaded());

    expect(find.text('No description.'), findsOneWidget);
  });

  testWidgets('Back comes first for the keyboard, then Play', (tester) async {
    useKeyboardHighlight();
    var wentBack = 0;
    await pump(
      tester,
      sources: SourcesLoaded(playable: [source]),
      onBack: () => wentBack++,
    );

    await pressTab(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(wentBack, 1);

    await pressTab(tester);
    expect(focusIsIn(find.byType(PrimaryButton)), isTrue);
  });

  testWidgets('a phone goes back by the icon and names it for screen readers '
      'only', (tester) async {
    useViewSize(tester, referencePhone);
    var wentBack = 0;
    await pump(
      tester,
      sources: const SourcesLoaded(),
      onBack: () => wentBack++,
    );

    expect(find.text('Back'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Back'));

    expect(wentBack, 1);
  });

  testWidgets('a desktop goes back by the icon and by its label', (
    tester,
  ) async {
    useViewSize(tester, const Size(1440, 900));
    var wentBack = 0;
    await pump(
      tester,
      sources: const SourcesLoaded(),
      onBack: () => wentBack++,
    );

    await tester.tap(find.byIcon(Icons.arrow_back));
    expect(wentBack, 1);
    await tester.tap(find.text('Back'));
    expect(wentBack, 2);
    expect(find.bySemanticsLabel('Back'), findsOneWidget);
  });

  testWidgets('the still falls back to the poster', (tester) async {
    const still = 'asset:assets/demo/images/sintel-backdrop.webp';
    const poster = 'asset:assets/demo/images/sintel-poster.webp';
    String? pictureOf() =>
        tester.widget<StillPicture>(find.byType(StillPicture)).path;

    await pump(
      tester,
      sources: const SourcesLoaded(),
      detail: const TmdbMovieDetails(
        id: 1,
        title: 'Sintel',
        posterPath: poster,
        backdropPath: still,
      ),
    );
    expect(pictureOf(), still);
    expect(tester.widget<FilmStill>(find.byType(FilmStill)).poster, poster);

    await pump(
      tester,
      sources: const SourcesLoaded(),
      detail: const TmdbMovieDetails(
        id: 1,
        title: 'Sintel',
        posterPath: poster,
      ),
    );
    expect(pictureOf(), poster);
  });

  testWidgets('people and similar films open their pages', (tester) async {
    useViewSize(tester, const Size(1440, 1400));
    final opened = <String>[];
    Widget record(BuildContext _, GoRouterState state) {
      opened.add(state.uri.path);
      return const Scaffold();
    }

    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            body: DetailContent(
              detail: const TmdbMovieDetails(
                id: 1,
                title: 'Dune',
                cast: [
                  TmdbCreditPerson(id: 7, name: 'Zendaya', character: 'Chani'),
                ],
                similar: [TmdbMovie(id: 3, title: 'Arrival')],
              ),
              sources: const SourcesLoaded(),
              onBack: () {},
              onPlay: () {},
              onRetrySources: () {},
            ),
          ),
        ),
        GoRoute(path: AppRoutes.personPattern, builder: record),
        GoRoute(path: AppRoutes.detailPattern, builder: record),
      ],
    );
    addTearDown(router.dispose);
    await pumpRouterApp(tester, router);

    for (final label in ['Zendaya\nChani', 'Arrival']) {
      final target = find.bySemanticsLabel(label);
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
      router.pop();
      await tester.pumpAndSettle();
    }

    expect(opened, [AppRoutes.person(7), AppRoutes.detail(3)]);
  });
}
