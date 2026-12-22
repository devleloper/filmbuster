import 'package:filmbuster/domain/models/tmdb_person_details.dart';
import 'package:filmbuster/presentation/features/person/widgets/person_hero.dart';
import 'package:filmbuster/presentation/widgets/media_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/app.dart';
import '../../../support/inter.dart';
import '../../../support/test_view.dart';

const _withoutPortrait = PersonHero(
  person: TmdbPersonDetails(id: 1, name: 'Sacha Goedegebure'),
);

void main() {
  setUpAll(loadInter);

  testWidgets(
    'a person without a portrait shows initials, not a poster placeholder',
    (tester) async {
      await tester.pumpWidget(inApp(_withoutPortrait));

      expect(find.text('SG'), findsOneWidget);
      expect(find.text('No poster'), findsNothing);
    },
  );

  for (final (screen, size, portrait) in [
    ('a phone', referencePhone, 80.0),
    ('a desktop', const Size(1280, 800), 104.0),
  ]) {
    testWidgets('a person without a portrait keeps its size on $screen', (
      tester,
    ) async {
      useViewSize(tester, size);
      await tester.pumpWidget(inApp(_withoutPortrait));

      expect(tester.getSize(find.byType(MediaImage)), Size.square(portrait));
    });
  }

  testWidgets('screen readers get the name as a heading, without initials', (
    tester,
  ) async {
    await tester.pumpWidget(inApp(_withoutPortrait));

    expect(
      tester.getSemantics(find.text('Sacha Goedegebure')),
      isSemantics(label: 'Sacha Goedegebure', isHeader: true),
    );
    expect(find.bySemanticsLabel(RegExp('SG')), findsNothing);
  });

  testWidgets('names the profession and tells the biography', (tester) async {
    await tester.pumpWidget(
      inApp(
        const PersonHero(
          person: TmdbPersonDetails(
            id: 1,
            name: 'Sacha Goedegebure',
            biography: ' Directed Big Buck Bunny. ',
            knownForDepartment: 'Directing',
          ),
        ),
      ),
    );

    expect(find.text('Director'), findsOneWidget);
    expect(find.text('Directed Big Buck Bunny.'), findsOneWidget);
  });

  testWidgets('a blank biography takes no room', (tester) async {
    await tester.pumpWidget(inApp(_withoutPortrait));
    final height = tester.getSize(find.byType(PersonHero)).height;

    await tester.pumpWidget(
      inApp(
        const PersonHero(
          person: TmdbPersonDetails(
            id: 1,
            name: 'Sacha Goedegebure',
            biography: '  ',
          ),
        ),
      ),
    );

    expect(tester.getSize(find.byType(PersonHero)).height, height);
  });

  testWidgets('the biography keeps a readable line length on wide screens', (
    tester,
  ) async {
    useViewSize(tester, const Size(1366, 1024));
    final biography = 'Directed several open films. ' * 20;

    await tester.pumpWidget(
      inApp(
        PersonHero(
          person: TmdbPersonDetails(
            id: 1,
            name: 'Sacha Goedegebure',
            biography: biography,
          ),
        ),
      ),
    );

    expect(
      tester.getSize(find.text(biography.trim())).width,
      lessThanOrEqualTo(720),
    );
  });
}
