import 'package:filmbuster/presentation/theme/app_theme.dart';
import 'package:filmbuster/presentation/widgets/glass_surface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app.dart';
import '../support/test_view.dart';

void main() {
  const child = Key('child');

  Future<void> pumpSurface(WidgetTester tester) => tester.pumpWidget(
    inApp(
      const Center(
        child: GlassSurface(
          padding: EdgeInsets.all(AppSpacing.xxl),
          child: SizedBox(key: child, width: 100, height: 50),
        ),
      ),
    ),
  );

  testWidgets('blurs what lies behind and pads its child', (tester) async {
    await pumpSurface(tester);

    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(
      tester.getTopLeft(find.byKey(child)) -
          tester.getTopLeft(find.byType(GlassSurface)),
      const Offset(AppSpacing.xxl, AppSpacing.xxl),
    );
  });

  testWidgets('is opaque with high contrast', (tester) async {
    useAccessibilityFeatures(
      tester,
      const FakeAccessibilityFeatures(highContrast: true),
    );
    await pumpSurface(tester);

    expect(find.byType(BackdropFilter), findsNothing);
    final fills = tester
        .widgetList<DecoratedBox>(
          find.descendant(
            of: find.byType(GlassSurface),
            matching: find.byType(DecoratedBox),
          ),
        )
        .map((box) => (box.decoration as BoxDecoration).color);
    expect(fills, contains(AppColors.glassOpaque));
    expect(AppColors.glassOpaque.a, 1);
  });
}
