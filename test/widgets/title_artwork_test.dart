import 'package:filmbuster/domain/models/title_artwork.dart';
import 'package:filmbuster/presentation/widgets/film_title.dart';
import 'package:filmbuster/presentation/widgets/title_artwork.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TitleArtworkView.layoutBoxFor', () {
    test(
      'adapts wide, standard, square, and vertical logos without overflow',
      () {
        final wide = TitleArtworkView.layoutBoxFor(
          aspectRatio: 4.5,
          maxWidth: 440,
          compact: false,
        );
        expect(wide.width, lessThanOrEqualTo(440));
        expect(wide.height, lessThanOrEqualTo(96));

        final square = TitleArtworkView.layoutBoxFor(
          aspectRatio: 1.0,
          maxWidth: 440,
          compact: false,
        );
        expect(square.height, lessThanOrEqualTo(108));
        expect(square.width, closeTo(square.height, 0.5));

        final vertical = TitleArtworkView.layoutBoxFor(
          aspectRatio: 0.6,
          maxWidth: 260,
          compact: true,
        );
        expect(vertical.height, lessThanOrEqualTo(68));
        expect(vertical.width, lessThan(vertical.height));
      },
    );
  });

  testWidgets('falls back cleanly to FilmTitle when artwork is null', (
    tester,
  ) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: TitleArtworkView(
          title: 'Бойцовский клуб',
          artwork: null,
          compact: false,
          fallbackSize: 76,
          fallbackMinSize: 48,
        ),
      ),
    );
    expect(find.byType(FilmTitle), findsOneWidget);
    expect(find.text('Бойцовский клуб'), findsOneWidget);
  });

  testWidgets('exposes localized title semantics when artwork is present', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: SizedBox(
          width: 400,
          child: TitleArtworkView(
            title: 'Интерстеллар',
            artwork: TitleArtwork(
              url: 'https://image.tmdb.org/t/p/w500/interstellar_ru.png',
              aspectRatio: 3.2,
              language: 'ru',
            ),
            compact: false,
            fallbackSize: 76,
            fallbackMinSize: 48,
          ),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Интерстеллар'), findsOneWidget);
    handle.dispose();
  });
}
