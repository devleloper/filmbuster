import 'package:cached_network_image/cached_network_image.dart';
import 'package:filmbuster/presentation/theme/app_theme.dart';
import 'package:filmbuster/presentation/widgets/artwork/artwork_direction.dart';
import 'package:filmbuster/presentation/widgets/media_image.dart';
import 'package:filmbuster/presentation/widgets/still/still_picture.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app.dart';
import '../../support/contrast.dart';
import '../../support/test_view.dart';

const _sintel = 'asset:assets/demo/images/sintel-backdrop.webp';
const _spring = 'asset:assets/demo/images/spring-backdrop.webp';

const _desktop = Size(1440, 900);

void main() {
  Future<Rect> pumpStill(
    WidgetTester tester, {
    required Size window,
    String? path = _spring,
    double textEnd = 0,
  }) async {
    useViewSize(tester, window);
    await tester.pumpWidget(
      inApp(
        Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            height: 500,
            child: StillPicture(
              path: path,
              size: Size(window.width, 500),
              textEnd: textEnd,
              textShare: 0.432,
            ),
          ),
        ),
      ),
    );
    return tester.getRect(find.byType(MediaImage));
  }

  testWidgets('spans the width of a phone', (tester) async {
    final picture = await pumpStill(tester, window: referencePhone);

    expect(picture, Offset.zero & Size(referencePhone.width, 500));
  });

  testWidgets('leaves the left side of a desktop to the text', (tester) async {
    final picture = await pumpStill(tester, window: _desktop);

    expect(picture.left, greaterThan(100));
    expect(picture.right, _desktop.width);
    expect(picture.height, 500);
  });

  testWidgets('starts further right when the subject stands on the left', (
    tester,
  ) async {
    final plain = await pumpStill(tester, window: _desktop);
    final narrow = await pumpStill(tester, window: _desktop, path: _sintel);

    expect(narrow.left, greaterThan(plain.left));
    expect(narrow.right, plain.right);
  });

  LinearGradient fadeOf(WidgetTester tester) {
    final fade = tester.widget<DecoratedBox>(
      find.descendant(
        of: find.byType(StillPicture),
        matching: find.byType(DecoratedBox),
      ),
    );
    return (fade.decoration as BoxDecoration).gradient! as LinearGradient;
  }

  Color colorAt(LinearGradient gradient, double place) {
    final stops = gradient.stops!;
    final next = stops.indexWhere((stop) => stop >= place);
    final part = (place - stops[next - 1]) / (stops[next] - stops[next - 1]);
    return Color.lerp(gradient.colors[next - 1], gradient.colors[next], part)!;
  }

  for (final width in [650.0, 768.0, 900.0, 1000.0]) {
    testWidgets('text stays readable on a white still at $width', (
      tester,
    ) async {
      const textEnd = 510.0;
      final picture = await pumpStill(
        tester,
        window: Size(width, 800),
        textEnd: textEnd,
      );

      final fade = colorAt(
        fadeOf(tester),
        (textEnd - picture.left) / picture.width,
      );
      final behindText = Color.alphaBlend(fade, Colors.white);
      expect(
        contrastRatio(AppColors.textPrimary, behindText),
        greaterThanOrEqualTo(4.5),
      );
    });
  }

  testWidgets('the fade stays put where the text leaves the still free', (
    tester,
  ) async {
    await pumpStill(tester, window: _desktop);
    final plain = fadeOf(tester).stops;
    await pumpStill(tester, window: _desktop, textEnd: 622);

    expect(fadeOf(tester).stops, plain);
  });

  testWidgets('a cropped still keeps its subject in view', (tester) async {
    await pumpStill(tester, window: referencePhone, path: _sintel);

    final image = tester.widget<Image>(find.byType(Image));
    expect(image.alignment, ArtworkDirection.of(_sintel).subject);
    expect(image.alignment, isNot(Alignment.center));
    expect(image.fit, BoxFit.cover);
  });

  testWidgets('a film without a still leaves the background empty', (
    tester,
  ) async {
    await pumpStill(tester, window: referencePhone, path: null);

    expect(find.byType(Image), findsNothing);
    expect(
      find.descendant(
        of: find.byType(MediaImage),
        matching: find.byType(ColoredBox),
      ),
      findsNothing,
    );
  });

  testWidgets('a still that is loading leaves the background empty', (
    tester,
  ) async {
    await pumpStill(tester, window: referencePhone, path: '/still.jpg');

    expect(find.byType(CachedNetworkImage), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(MediaImage),
        matching: find.byType(ColoredBox),
      ),
      findsNothing,
    );
    await unmountApp(tester);
  });

  testWidgets('screen readers skip it', (tester) async {
    await pumpStill(tester, window: referencePhone);

    expect(
      find.ancestor(
        of: find.byType(Image),
        matching: find.byType(ExcludeSemantics),
      ),
      findsWidgets,
    );
  });
}
