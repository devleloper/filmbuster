import 'package:filmbuster/presentation/theme/app_theme.dart';
import 'package:filmbuster/presentation/widgets/app_progress_bar.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app.dart';
import '../support/test_view.dart';

void main() {
  testWidgets('renders at AppSizes.progressTrack height with pill radius and '
      'semantics percentage', (tester) async {
    await tester.pumpWidget(
      inApp(
        const Center(
          child: SizedBox(
            width: 200,
            child: AppProgressBar(value: 0.34, semanticLabel: 'Download'),
          ),
        ),
      ),
    );

    expect(
      tester.getSize(find.byType(AppProgressBar)),
      const Size(200, AppSizes.progressTrack),
    );
    expect(
      tester.widget<ClipRRect>(find.byType(ClipRRect)).borderRadius,
      AppRadius.pillAll,
    );
    expect(
      tester.getSemantics(find.byType(AppProgressBar)),
      isSemantics(label: 'Download', value: '34 percent'),
    );
  });

  testWidgets('clamps values outside 0..1', (tester) async {
    await tester.pumpWidget(
      inApp(
        const Center(
          child: SizedBox(width: 200, child: AppProgressBar(value: 1.5)),
        ),
      ),
    );
    expect(
      tester.getSemantics(find.byType(AppProgressBar)),
      isSemantics(value: '100 percent'),
    );

    await tester.pumpWidget(
      inApp(
        const Center(
          child: SizedBox(width: 200, child: AppProgressBar(value: -0.25)),
        ),
      ),
    );
    expect(
      tester.getSemantics(find.byType(AppProgressBar)),
      isSemantics(value: '0 percent'),
    );
  });

  testWidgets('with reduced motion, updates value in a single frame', (
    tester,
  ) async {
    reduceMotion(tester);
    Widget bar(double value) => inApp(
      Center(
        child: SizedBox(width: 200, child: AppProgressBar(value: value)),
      ),
    );

    await tester.pumpWidget(bar(0.2));
    await tester.pumpWidget(bar(0.8));
    await tester.pump();

    expect(tester.binding.hasScheduledFrame, isFalse);
    final fill = tester.widget<AnimatedFractionallySizedBox>(
      find.byType(AnimatedFractionallySizedBox),
    );
    expect(fill.widthFactor, 0.8);
  });
}
