import 'package:filmbuster/presentation/widgets/film_title.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app.dart';
import '../support/inter.dart';
import '../support/test_view.dart';
import '../support/text_layout.dart';

const _short = 'Sintel';
const _medium = 'Big Buck Bunny';
const _long = 'The Assassination of Jesse James by the Coward Robert Ford';

void main() {
  setUpAll(loadInter);

  Future<RenderParagraph> pumpTitle(
    WidgetTester tester,
    String title, {
    double width = 320,
    double? wrapSize,
  }) async {
    await tester.pumpWidget(
      inApp(
        Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: width,
            child: FilmTitle(title, size: 60, minSize: 30, wrapSize: wrapSize),
          ),
        ),
      ),
    );
    return tester.renderObject<RenderParagraph>(find.text(title));
  }

  double sizeOf(RenderParagraph title) => title.text.style!.fontSize!;

  testWidgets('a short title takes the full size on one line', (tester) async {
    final title = await pumpTitle(tester, _short);

    expect(sizeOf(title), 60);
    expectOneLine(title, textScale: 1);
  });

  testWidgets('a title too wide for its line shrinks until it fits', (
    tester,
  ) async {
    final title = await pumpTitle(tester, _medium);

    expect(sizeOf(title), allOf(lessThan(60), greaterThanOrEqualTo(30)));
    expectOneLine(title, textScale: 1);
    expect(
      title.getMaxIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(320.5),
    );
  });

  testWidgets('a title that would get too small wraps instead', (tester) async {
    final title = await pumpTitle(tester, _long);

    expect(sizeOf(title), 30);
    expect(title.size.height, greaterThan(30 * 2));
    expect(title.size.width, lessThanOrEqualTo(320));
    expect(title.didExceedMaxLines, isFalse);
  });

  testWidgets('a wrapped title takes its own size when one is given', (
    tester,
  ) async {
    expect(sizeOf(await pumpTitle(tester, _long, wrapSize: 24)), 24);
    expect(sizeOf(await pumpTitle(tester, _short, wrapSize: 24)), 60);
  });

  testWidgets('a wider line lets the title grow back', (tester) async {
    final narrow = sizeOf(await pumpTitle(tester, _medium));
    final wide = sizeOf(await pumpTitle(tester, _medium, width: 700));

    expect(narrow, lessThan(wide));
    expect(wide, 60);
  });

  testWidgets('a title that needs more than three lines is cut with an '
      'ellipsis', (tester) async {
    final title = await pumpTitle(tester, _long * 3);

    expect(title.maxLines, 3);
    expect(title.overflow, TextOverflow.ellipsis);
    expect(title.didExceedMaxLines, isTrue);
  });

  testWidgets('large text counts when the title is fitted', (tester) async {
    final regular = sizeOf(await pumpTitle(tester, _short));
    useTextScale(tester, 2);
    final large = await pumpTitle(tester, _short);

    expect(sizeOf(large), lessThan(regular));
    expectOneLine(large, textScale: 2);
    expect(tester.takeException(), isNull);
  });
}
