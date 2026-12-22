import 'package:filmbuster/core/error/app_failure.dart';
import 'package:filmbuster/core/router/app_routes.dart';
import 'package:filmbuster/domain/models/tmdb_movie.dart';
import 'package:filmbuster/domain/models/tmdb_person_details.dart';
import 'package:filmbuster/presentation/features/person/bloc/person_cubit.dart';
import 'package:filmbuster/presentation/features/person/layouts/person_layout.dart';
import 'package:filmbuster/presentation/widgets/film_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../../support/app.dart';
import '../../../support/inter.dart';
import '../../../support/mocks.dart';
import '../../../support/test_view.dart';
import '../../../support/text_layout.dart';

void main() {
  late MockPersonRepository people;

  setUpAll(loadInter);
  setUp(() => people = MockPersonRepository());

  void stubPerson(String name, {List<TmdbMovie> movies = const []}) {
    when(
      () => people.getDetails(1),
    ).thenAnswer((_) async => TmdbPersonDetails(id: 1, name: name));
    when(() => people.getMovies(1)).thenAnswer((_) async => movies);
  }

  Future<PersonCubit> loadPerson() async {
    final cubit = PersonCubit(people, 1);
    addTearDown(cubit.close);
    await cubit.load();
    return cubit;
  }

  Future<void> pumpPerson(WidgetTester tester) async {
    final cubit = await loadPerson();
    await tester.pumpWidget(
      inApp(BlocProvider.value(value: cubit, child: const PersonLayout())),
    );
  }

  testWidgets('the name is a 30 pt semibold heading on a phone', (
    tester,
  ) async {
    useViewSize(tester, referencePhone);
    stubPerson('Sacha Goedegebure');
    await pumpPerson(tester);

    final name = find.text('Sacha Goedegebure');
    expect(drawnStyleOf(tester, name).fontSize, 30);
    expect(drawnStyleOf(tester, name).fontWeight, FontWeight.w600);
    expect(tester.getSemantics(name), isSemantics(isHeader: true));
  });

  testWidgets('a long name shows in full on the narrowest phone', (
    tester,
  ) async {
    useViewSize(tester, compactPhone);
    stubPerson('Isabella Montgomery-Lee');
    await pumpPerson(tester);

    final name = tester.renderObject<RenderParagraph>(
      find.text('Isabella Montgomery-Lee'),
    );
    expect(name.didExceedMaxLines, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a person without films says so under Filmography', (
    tester,
  ) async {
    stubPerson('Sacha Goedegebure');
    await pumpPerson(tester);

    expect(
      tester.getSemantics(find.text('Filmography')),
      isSemantics(isHeader: true),
    );
    expect(find.text('No films listed.'), findsOneWidget);
    expect(find.byType(FilmCard), findsNothing);
  });

  testWidgets('Retry loads a person that failed to load', (tester) async {
    stubPerson('Sacha Goedegebure');
    when(() => people.getDetails(1)).thenThrow(const NetworkFailure());
    await pumpPerson(tester);
    expect(find.text('Go back'), findsOneWidget);

    stubPerson('Sacha Goedegebure', movies: const [Fixtures.movie]);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Sacha Goedegebure'), findsOneWidget);
    expect(find.byType(FilmCard), findsOneWidget);
  });

  testWidgets('a film from the filmography opens its page', (tester) async {
    useViewSize(tester, referencePhone);
    stubPerson('Sacha Goedegebure', movies: const [Fixtures.movie]);
    final cubit = await loadPerson();
    String? opened;
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) =>
              BlocProvider.value(value: cubit, child: const PersonLayout()),
        ),
        GoRoute(
          path: AppRoutes.detailPattern,
          builder: (_, state) {
            opened = state.uri.path;
            return const Scaffold();
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await pumpRouterApp(tester, router);

    await tester.tap(find.text(Fixtures.movie.title));
    await tester.pumpAndSettle();

    expect(opened, AppRoutes.detail(Fixtures.movie.id));
    await unmountApp(tester);
  });
}
