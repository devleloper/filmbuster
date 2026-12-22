import 'package:filmbuster/presentation/theme/app_theme.dart';
import 'package:filmbuster/presentation/widgets/ambient/ambient_light.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_view.dart';
import 'manual_palette.dart';

const _teal = Color(0xFF175968);
const _amber = Color(0xFF965226);

void main() {
  late ManualPalette palette;

  setUp(() => palette = ManualPalette());

  Future<void> pumpLight(WidgetTester tester, String? picture) =>
      tester.pumpWidget(
        MediaQuery.fromView(
          view: tester.view,
          child: AmbientLight(
            picture: picture,
            palette: palette,
            opacity: 0.3,
            blur: 40,
          ),
        ),
      );

  Color? targetTone(WidgetTester tester) => tester
      .widget<TweenAnimationBuilder<Color?>>(
        find.byType(TweenAnimationBuilder<Color?>),
      )
      .tween
      .end;

  testWidgets('starts in the colour of a picture already known', (
    tester,
  ) async {
    palette.know('/dune.jpg', _teal);

    await pumpLight(tester, '/dune.jpg');

    expect(targetTone(tester), _teal);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('stays dark until the colour of the picture is found', (
    tester,
  ) async {
    await pumpLight(tester, '/dune.jpg');
    expect(targetTone(tester), AppColors.background);

    palette.answer('/dune.jpg', _teal);
    await tester.pumpAndSettle();

    expect(targetTone(tester), _teal);
  });

  testWidgets('keeps the previous colour while the next one is looked up', (
    tester,
  ) async {
    palette.know('/dune.jpg', _teal);
    await pumpLight(tester, '/dune.jpg');

    await pumpLight(tester, '/arrival.jpg');
    expect(targetTone(tester), _teal);

    palette.answer('/arrival.jpg', _amber);
    await tester.pumpAndSettle();
    expect(targetTone(tester), _amber);
  });

  testWidgets('changes colour quickly with reduced motion', (tester) async {
    reduceMotion(tester);
    palette
      ..know('/dune.jpg', _teal)
      ..know('/arrival.jpg', _amber);
    await pumpLight(tester, '/dune.jpg');

    await pumpLight(tester, '/arrival.jpg');
    await tester.pump(AppDurations.instant);
    await tester.pump();

    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('lets taps through to what lies under it', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MediaQuery.fromView(
        view: tester.view,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => taps++,
                ),
              ),
              Positioned.fill(
                child: AmbientLight(
                  picture: '/dune.jpg',
                  palette: palette,
                  opacity: 0.3,
                  blur: 40,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    await tester.tapAt(tester.getCenter(find.byType(AmbientLight)));

    expect(taps, 1);
  });
}
