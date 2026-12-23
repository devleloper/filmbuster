import 'package:filmbuster/core/router/app_routes.dart';
import 'package:filmbuster/domain/models/tmdb_credit_person.dart';
import 'package:filmbuster/presentation/features/detail/widgets/crew_section.dart';
import 'package:filmbuster/presentation/widgets/app_focusable.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../../support/app.dart';
import '../../../support/focus.dart';
import '../../../support/inter.dart';
import '../../../support/test_view.dart';

const _director = TmdbCreditPerson(
  id: 1,
  name: 'Sacha Goedegebure',
  job: 'Director',
  department: 'Directing',
);

const _actor = TmdbCreditPerson(id: 2, name: 'Bunny', character: 'Big Buck');

final _tiles = find.byType(AppFocusable);

List<TmdbCreditPerson> _actors(int count) => [
  for (var id = 1; id <= count; id++)
    TmdbCreditPerson(id: id, name: 'Actor $id', character: 'Role $id'),
];

Future<void> _pump(
  WidgetTester tester, {
  List<TmdbCreditPerson> cast = const [_actor],
  List<TmdbCreditPerson> crew = const [_director],
  double textScale = 1,
}) {
  useViewSize(tester, referencePhone);
  useTextScale(tester, textScale);
  return tester.pumpWidget(
    inApp(
      SingleChildScrollView(
        child: CrewSection(cast: cast, crew: crew),
      ),
    ),
  );
}

/// The section on a page from which people open; the returned list collects
/// the opened addresses.
Future<List<String>> _pumpWithRoutes(
  WidgetTester tester, {
  required List<TmdbCreditPerson> cast,
}) async {
  useViewSize(tester, referencePhone);
  final opened = <String>[];
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => Scaffold(
          body: CrewSection(cast: cast, crew: const []),
        ),
      ),
      GoRoute(
        path: AppRoutes.personPattern,
        builder: (_, state) {
          opened.add(state.uri.path);
          return const Scaffold();
        },
      ),
    ],
  );
  addTearDown(router.dispose);
  await pumpRouterApp(tester, router);
  return opened;
}

void main() {
  setUpAll(loadInter);

  for (final scale in [1.0, 1.3, 2.0]) {
    testWidgets('text scale $scale: name breaks between words, never inside', (
      tester,
    ) async {
      await _pump(tester, textScale: scale);

      expect(tester.takeException(), isNull);
      expect(find.text('Director'), findsOneWidget);
      final name = tester.renderObject<RenderParagraph>(
        find.text(_director.name),
      );
      final surname = TextSelection(
        baseOffset: _director.name.indexOf('Goedegebure'),
        extentOffset: _director.name.length,
      );
      final lines = {
        for (final box in name.getBoxesForSelection(surname)) box.top,
      };
      expect(lines, hasLength(1));
    });
  }

  testWidgets('at the default text size the name fits whole', (tester) async {
    await _pump(tester);

    final name = tester.renderObject<RenderParagraph>(
      find.text(_director.name),
    );
    expect(name.didExceedMaxLines, isFalse);
  });

  testWidgets('is titled by whom it lists', (tester) async {
    await _pump(tester);
    expect(
      tester.getSemantics(find.text('Cast and crew')),
      isSemantics(isHeader: true),
    );

    await _pump(tester, cast: const []);
    expect(find.text('Cast and crew'), findsNothing);
    expect(
      tester.getSemantics(find.text('Film crew')),
      isSemantics(isHeader: true),
    );
  });

  testWidgets('nobody to list leaves no heading behind', (tester) async {
    await _pump(
      tester,
      cast: const [],
      crew: const [
        TmdbCreditPerson(
          id: 20,
          name: 'Mixer',
          job: 'Sound Mixer',
          department: 'Sound',
        ),
      ],
    );

    expect(find.byType(Text), findsNothing);
  });

  testWidgets('shows twelve actors, then key crew not already shown', (
    tester,
  ) async {
    await _pump(
      tester,
      cast: _actors(13),
      crew: const [
        TmdbCreditPerson(
          id: 1,
          name: 'Actor 1',
          job: 'Director',
          department: 'Directing',
        ),
        TmdbCreditPerson(
          id: 20,
          name: 'Mixer',
          job: 'Sound Mixer',
          department: 'Sound',
        ),
        TmdbCreditPerson(
          id: 21,
          name: 'Author',
          job: 'Writer',
          department: 'Writing',
        ),
      ],
    );

    expect(_tiles, findsNWidgets(13));
    expect(find.text('Actor 1'), findsOneWidget);
    expect(find.text('Actor 13'), findsNothing);
    expect(find.text('Director'), findsNothing);
    expect(find.text('Mixer'), findsNothing);
    expect(find.text('Author'), findsOneWidget);
  });

  testWidgets('a person is one button that reads the name and the role', (
    tester,
  ) async {
    await _pump(tester);

    expect(
      tester.getSemantics(find.bySemanticsLabel('Sacha Goedegebure\nDirector')),
      isSemantics(isButton: true, hasTapAction: true, isFocusable: true),
    );
    expect(
      tester.getSize(_tiles.first).height,
      greaterThanOrEqualTo(kMinInteractiveDimension),
    );
  });

  testWidgets('a tap opens the person', (tester) async {
    final opened = await _pumpWithRoutes(tester, cast: const [_actor]);

    await tester.tap(find.text('Bunny'));
    await tester.pumpAndSettle();

    expect(opened, [AppRoutes.person(_actor.id)]);
  });

  testWidgets('the keyboard reaches people past the edge and opens them', (
    tester,
  ) async {
    useKeyboardHighlight();
    final opened = await _pumpWithRoutes(tester, cast: _actors(5));
    expect(find.text('Actor 4').hitTestable(), findsNothing);

    await pressTab(tester, 4);
    await tester.pumpAndSettle();

    expect(focusIsIn(_tiles.at(3)), isTrue);
    expect(find.text('Actor 4').hitTestable(), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(opened, [AppRoutes.person(4)]);
  });
}
