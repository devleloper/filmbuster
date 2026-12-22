import 'package:filmbuster/domain/models/tmdb_movie.dart';
import 'package:filmbuster/l10n/app_localizations_en.dart';
import 'package:filmbuster/l10n/app_localizations_ru.dart';
import 'package:filmbuster/presentation/widgets/meta_line.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app.dart';

const _sintel = TmdbMovie(
  id: 1,
  title: 'Sintel',
  releaseDate: '2010-09-30',
  runtime: 15,
);

void main() {
  testWidgets('sets facts off with dots, which screen readers do not hear', (
    tester,
  ) async {
    await tester.pumpWidget(inApp(const MetaLine(['2010', 'Fantasy'])));

    expect(find.text('2010    ·    Fantasy'), findsOneWidget);
    expect(find.bySemanticsLabel('2010, Fantasy'), findsOneWidget);
  });

  testWidgets('names the year and length of a movie in the language of the '
      'app', (tester) async {
    await tester.pumpWidget(inApp(MetaLine.of(_sintel, AppLocalizationsEn())));
    expect(find.bySemanticsLabel('2010, 15 min'), findsOneWidget);

    await tester.pumpWidget(inApp(MetaLine.of(_sintel, AppLocalizationsRu())));
    expect(find.bySemanticsLabel('2010, 15 мин'), findsOneWidget);
  });

  testWidgets('takes no room without facts', (tester) async {
    await tester.pumpWidget(
      inApp(
        Center(
          child: MetaLine.of(
            const TmdbMovie(id: 1, title: 'Sintel'),
            AppLocalizationsEn(),
          ),
        ),
      ),
    );

    expect(find.byType(Text), findsNothing);
    expect(tester.getSize(find.byType(MetaLine)), Size.zero);
  });
}
