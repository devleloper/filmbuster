import 'package:filmbuster/core/utils/responsive.dart';
import 'package:filmbuster/presentation/features/detail/widgets/film_facts.dart';
import 'package:filmbuster/presentation/features/detail/widgets/film_page_metrics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _windows = [
  Size(360, 640),
  Size(390, 844),
  Size(844, 390),
  Size(768, 1024),
  Size(1280, 720),
  Size(1440, 900),
  Size(1920, 1080),
];

void main() {
  Future<(ResponsiveLayout, FilmPageMetrics)> metricsIn(
    WidgetTester tester,
    Size window, {
    EdgeInsets safeArea = EdgeInsets.zero,
  }) async {
    late ResponsiveLayout layout;
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(size: window, padding: safeArea),
        child: Builder(
          builder: (context) {
            layout = ResponsiveLayout.of(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    return (layout, FilmPageMetrics.of(layout));
  }

  for (final window in _windows) {
    testWidgets('the poster stands on the still, clear of the back button, in '
        'a ${window.width.toInt()}x${window.height.toInt()} window', (
      tester,
    ) async {
      final (layout, metrics) = await metricsIn(tester, window);
      final poster = FilmFacts.posterSizeFor(layout);

      expect(
        metrics.factsTop,
        greaterThanOrEqualTo(layout.glassButtonTop + 48),
      );
      expect(
        metrics.factsTop + poster.height,
        lessThanOrEqualTo(metrics.stillHeight),
      );
    });
  }

  testWidgets('a tall status bar pushes the poster down with the button', (
    tester,
  ) async {
    const window = Size(844, 390);
    final (_, plain) = await metricsIn(tester, window);
    final (_, pushed) = await metricsIn(
      tester,
      window,
      safeArea: const EdgeInsets.only(top: 59),
    );

    expect(pushed.factsTop, greaterThanOrEqualTo(59 + 48));
    expect(pushed.factsTop, greaterThan(plain.factsTop));
  });

  for (final width in [390.0, 1440.0]) {
    testWidgets('a ${width.toInt()} dp wide window grows the still with its '
        'height and stops shrinking it in a low one', (tester) async {
      final (_, tall) = await metricsIn(tester, Size(width, 1000));
      final (_, medium) = await metricsIn(tester, Size(width, 700));
      final (_, low) = await metricsIn(tester, Size(width, 390));
      final (_, lowest) = await metricsIn(tester, Size(width, 300));

      expect(medium.stillHeight, lessThan(tall.stillHeight));
      expect(low.stillHeight, lessThan(medium.stillHeight));
      expect(lowest.stillHeight, low.stillHeight);
    });
  }
}
