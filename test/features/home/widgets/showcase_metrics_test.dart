import 'package:filmbuster/core/utils/responsive.dart';
import 'package:filmbuster/presentation/features/home/widgets/showcase_metrics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _phone = Size(390, 844);
const _phoneOnItsSide = Size(844, 390);
const _laptop = Size(1280, 720);
const _desktops = [Size(1440, 900), Size(1920, 1080)];

void main() {
  Future<ShowcaseMetrics> metricsIn(WidgetTester tester, Size window) async {
    late ShowcaseMetrics metrics;
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(size: window),
        child: Builder(
          builder: (context) {
            metrics = ShowcaseMetrics.of(ResponsiveLayout.of(context));
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    return metrics;
  }

  for (final window in [_phone, _phoneOnItsSide, _laptop, ..._desktops]) {
    testWidgets('leaves room for the first shelf in a '
        '${window.width.toInt()}x${window.height.toInt()} window', (
      tester,
    ) async {
      final metrics = await metricsIn(tester, window);

      expect(window.height - metrics.height, greaterThanOrEqualTo(150));
    });
  }

  testWidgets('a phone keeps the controls below the still', (tester) async {
    final metrics = await metricsIn(tester, _phone);

    expect(metrics.height, greaterThan(metrics.stillHeight));
  });

  for (final window in [_phoneOnItsSide, _laptop, ..._desktops]) {
    testWidgets('the still reaches under the first shelf in a '
        '${window.width.toInt()}x${window.height.toInt()} window', (
      tester,
    ) async {
      final metrics = await metricsIn(tester, window);

      expect(metrics.stillHeight, greaterThan(metrics.height));
    });
  }

  for (final width in [390.0, 800.0, 1440.0]) {
    testWidgets('a ${width.toInt()} dp wide window grows the still with its '
        'height and stops shrinking it in a low one', (tester) async {
      final tall = await metricsIn(tester, Size(width, 1000));
      final medium = await metricsIn(tester, Size(width, 700));
      final low = await metricsIn(tester, Size(width, 320));
      final lowest = await metricsIn(tester, Size(width, 200));

      expect(medium.stillHeight, lessThan(tall.stillHeight));
      expect(low.stillHeight, lessThan(medium.stillHeight));
      expect(lowest.stillHeight, low.stillHeight);
    });
  }

  testWidgets('only a wide low window counts as low', (tester) async {
    expect((await metricsIn(tester, _phoneOnItsSide)).isLow, isTrue);
    expect((await metricsIn(tester, const Size(1280, 599))).isLow, isTrue);
    expect((await metricsIn(tester, const Size(1280, 600))).isLow, isFalse);
    expect((await metricsIn(tester, _laptop)).isLow, isFalse);
    expect((await metricsIn(tester, const Size(390, 500))).isLow, isFalse);
  });

  for (final window in [_phoneOnItsSide, _laptop, ..._desktops]) {
    testWidgets('the title starts below the header in a '
        '${window.width.toInt()}x${window.height.toInt()} window', (
      tester,
    ) async {
      const headerBottom = 28 + 48;

      final metrics = await metricsIn(tester, window);

      expect(metrics.titleTop, greaterThanOrEqualTo(headerBottom));
      expect(metrics.titleTop, lessThan(metrics.stillHeight / 2));
    });
  }

  testWidgets('a desktop shows a larger title than a tablet, which shows a '
      'larger one than a phone', (tester) async {
    final phone = await metricsIn(tester, _phone);
    final tablet = await metricsIn(tester, const Size(820, 1180));
    final desktop = await metricsIn(tester, _desktops.last);

    expect(tablet.titleSize, greaterThan(phone.titleSize));
    expect(desktop.titleSize, greaterThan(tablet.titleSize));
  });

  testWidgets('a very tall desktop window does not grow the title further', (
    tester,
  ) async {
    final tall = await metricsIn(tester, const Size(2560, 1440));
    final taller = await metricsIn(tester, const Size(2560, 2160));

    expect(taller.titleSize, tall.titleSize);
  });
}
