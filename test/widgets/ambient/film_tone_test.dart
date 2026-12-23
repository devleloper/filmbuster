import 'package:filmbuster/presentation/widgets/ambient/film_tone.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'manual_palette.dart';

const _teal = Color(0xFF175968);
const _amber = Color(0xFF965226);

void main() {
  late ManualPalette palette;
  Color? shown;

  setUp(() {
    palette = ManualPalette();
    shown = null;
  });

  Future<void> pumpTone(
    WidgetTester tester,
    String? picture, {
    ManualPalette? from,
  }) => tester.pumpWidget(
    FilmTone(
      picture: picture,
      palette: from ?? palette,
      builder: (_, tone) {
        shown = tone;
        return const SizedBox.shrink();
      },
    ),
  );

  testWidgets('a colour already known is there in the first frame', (
    tester,
  ) async {
    palette.know('/dune.jpg', _teal);

    await pumpTone(tester, '/dune.jpg');

    expect(shown, _teal);
  });

  testWidgets('there is no colour until it is found', (tester) async {
    await pumpTone(tester, '/dune.jpg');
    expect(shown, isNull);

    palette.answer('/dune.jpg', _teal);
    await tester.pumpAndSettle();

    expect(shown, _teal);
  });

  testWidgets('the previous colour stays while the next one is looked up', (
    tester,
  ) async {
    palette.know('/dune.jpg', _teal);
    await pumpTone(tester, '/dune.jpg');

    await pumpTone(tester, '/arrival.jpg');
    expect(shown, _teal);

    palette.answer('/arrival.jpg', _amber);
    await tester.pumpAndSettle();
    expect(shown, _amber);
  });

  testWidgets('a late answer for an earlier picture is ignored', (
    tester,
  ) async {
    await pumpTone(tester, '/dune.jpg');
    await pumpTone(tester, '/arrival.jpg');
    palette.answer('/arrival.jpg', _amber);
    await tester.pumpAndSettle();

    palette.answer('/dune.jpg', _teal);
    await tester.pumpAndSettle();

    expect(shown, _amber);
  });

  testWidgets('a late answer does not replace a colour that was known at '
      'once', (tester) async {
    palette.know('/arrival.jpg', _amber);
    await pumpTone(tester, '/dune.jpg');
    await pumpTone(tester, '/arrival.jpg');
    expect(shown, _amber);

    palette.answer('/dune.jpg', _teal);
    await tester.pumpAndSettle();

    expect(shown, _amber);
  });

  testWidgets('an answer after the widget is gone is ignored', (tester) async {
    await pumpTone(tester, '/dune.jpg');
    await tester.pumpWidget(const SizedBox.shrink());

    palette.answer('/dune.jpg', _teal);
    await tester.pump();

    expect(tester.takeException(), isNull);
  });

  testWidgets('another palette is asked again', (tester) async {
    palette.know('/dune.jpg', _teal);
    await pumpTone(tester, '/dune.jpg');

    await pumpTone(
      tester,
      '/dune.jpg',
      from: ManualPalette()..know('/dune.jpg', _amber),
    );

    expect(shown, _amber);
  });
}
