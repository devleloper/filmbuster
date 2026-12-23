import 'package:filmbuster/presentation/theme/app_theme.dart';
import 'package:filmbuster/presentation/widgets/person_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app.dart';
import '../support/contrast.dart';
import '../support/disk_assets.dart';
import '../support/inter.dart';
import '../support/test_view.dart';

void main() {
  setUpAll(loadInter);

  Future<void> pumpAvatar(
    WidgetTester tester, {
    String name = 'Denis Villeneuve',
    double size = 48,
    String? profilePath,
    String? filmPoster,
  }) => tester.pumpWidget(
    inApp(
      Center(
        child: PersonAvatar(
          name: name,
          profilePath: profilePath,
          filmPoster: filmPoster,
          size: size,
        ),
      ),
    ),
  );

  for (final (name, initials) in [
    ('Denis Villeneuve', 'DV'),
    ('Tony Leung Chiu-wai', 'TC'),
    ('Cher', 'C'),
    ('  ada   lovelace ', 'AL'),
    ('Андрей Тарковский', 'АТ'),
    ('', ''),
  ]) {
    test('the initials of "$name" are "$initials"', () {
      expect(PersonAvatar.initialsOf(name), initials);
    });
  }

  testWidgets('shows the initials when there is no portrait', (tester) async {
    await pumpAvatar(tester);

    expect(find.text('DV'), findsOneWidget);
    expect(tester.getSize(find.byType(PersonAvatar)), const Size.square(48));
  });

  testWidgets('leaves the initials out of screen readers', (tester) async {
    await pumpAvatar(tester);

    expect(find.bySemanticsLabel('DV'), findsNothing);
  });

  testWidgets('keeps wide initials inside the circle at double text size', (
    tester,
  ) async {
    useTextScale(tester, 2);
    await pumpAvatar(tester, name: 'Wim Wenders');

    final circle = tester.getRect(find.byType(PersonAvatar));
    final initials = tester.getRect(find.text('WW'));
    expect(initials.width, lessThan(circle.width));
    expect(initials.center, offsetMoreOrLessEquals(circle.center, epsilon: 1));
    expect(tester.takeException(), isNull);
  });

  for (final (background, poster) in [
    ('no film', null),
    for (final film in bundledCatalogContents().movies.values)
      (film.title, film.posterPath),
  ]) {
    testWidgets('keeps the initials at 4.5:1 on the colour of $background', (
      tester,
    ) async {
      await pumpAvatar(tester, filmPoster: poster);

      final circle = tester.widget<DecoratedBox>(
        find
            .ancestor(of: find.text('DV'), matching: find.byType(DecoratedBox))
            .first,
      );
      final fill = (circle.decoration as BoxDecoration).gradient!;
      final initials = tester.widget<Text>(find.text('DV'));
      for (final color in fill.colors) {
        expect(
          contrastRatio(initials.style!.color!, color),
          greaterThanOrEqualTo(4.5),
          reason: '$color',
        );
      }
    });
  }

  testWidgets('a film colours the initials', (tester) async {
    Color topOf(WidgetTester tester) {
      final circle = tester.widget<DecoratedBox>(
        find
            .ancestor(of: find.text('DV'), matching: find.byType(DecoratedBox))
            .first,
      );
      return (circle.decoration as BoxDecoration).gradient!.colors.first;
    }

    await pumpAvatar(tester);
    final plain = topOf(tester);
    await pumpAvatar(
      tester,
      filmPoster: 'asset:assets/demo/images/sintel-poster.webp',
    );

    expect(plain, AppColors.ambientSlate);
    expect(topOf(tester), AppColors.ambientTeal);
  });

  testWidgets('a portrait replaces the initials', (tester) async {
    await pumpAvatar(
      tester,
      profilePath: 'asset:assets/demo/images/sintel-poster.webp',
    );

    expect(find.byType(Image), findsOneWidget);
    expect(find.text('DV'), findsNothing);
  });
}
