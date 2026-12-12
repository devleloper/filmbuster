import 'package:filmbuster/presentation/theme/app_theme.dart';
import 'package:filmbuster/presentation/widgets/app_buttons.dart';
import 'package:filmbuster/presentation/widgets/glass_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app.dart';
import '../support/test_view.dart';

void main() {
  testWidgets('GlassSheet shows its title above the content on the frosted '
      'surface', (tester) async {
    await tester.pumpWidget(
      inApp(
        const Center(
          child: GlassSheet(title: 'Quality', child: Text('Auto')),
        ),
      ),
    );

    final surface = find.byType(GlassSheetSurface);
    expect(
      find.descendant(of: surface, matching: find.text('Quality')),
      findsOneWidget,
    );
    expect(
      tester.getTopLeft(find.text('Quality')).dy,
      lessThan(tester.getTopLeft(find.text('Auto')).dy),
    );
  });

  testWidgets('GlassSheet sizes to short content and caps tall content at '
      'modalMaxHeightFactor with pinned footer', (tester) async {
    useViewSize(tester, const Size(400, 800));

    await tester.pumpWidget(
      inApp(
        const Align(
          alignment: Alignment.bottomCenter,
          child: GlassSheet(
            title: 'Short',
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: Text('Brief body'),
            ),
          ),
        ),
      ),
    );
    final shortHeight = tester.getSize(find.byType(GlassSheet)).height;
    expect(shortHeight, lessThan(800 * 0.55));

    await tester.pumpWidget(
      inApp(
        Align(
          alignment: Alignment.bottomCenter,
          child: GlassSheet(
            title: 'Long',
            footer: PrimaryButton(
              onPressed: () {},
              child: const Text('Confirm'),
            ),
            child: SingleChildScrollView(
              child: Column(
                children: [
                  for (var i = 0; i < 40; i++)
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Text('Line $i'),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final tallHeight = tester.getSize(find.byType(GlassSheet)).height;
    expect(tallHeight, lessThanOrEqualTo(800 * AppSizes.modalMaxHeightFactor));
    expect(find.text('Confirm').hitTestable(), findsOneWidget);
  });

  testWidgets('GlassSheetSurface blurs what lies behind and pads its child', (
    tester,
  ) async {
    const child = Key('child');
    await tester.pumpWidget(
      inApp(
        const Center(
          child: GlassSheetSurface(
            padding: EdgeInsets.all(AppSpacing.xxl),
            child: SizedBox(key: child, width: 100, height: 50),
          ),
        ),
      ),
    );

    expect(find.byType(BackdropFilter), findsOneWidget);
    final inset =
        tester.getTopLeft(find.byKey(child)) -
        tester.getTopLeft(find.byType(GlassSheetSurface));
    expect(inset.dx, greaterThanOrEqualTo(AppSpacing.xxl));
    expect(inset.dy, greaterThanOrEqualTo(AppSpacing.xxl));
  });

  group('showGlassModal', () {
    Future<Future<String?>> openModal(
      WidgetTester tester, {
      required Size viewSize,
      NavigationMode navigationMode = NavigationMode.traditional,
    }) async {
      useViewSize(tester, viewSize);
      late Future<String?> result;

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(navigationMode: navigationMode),
              child: Scaffold(
                body: Builder(
                  builder: (context) => Center(
                    child: PrimaryButton(
                      onPressed: () {
                        result = showGlassModal<String>(
                          context: context,
                          title: 'Modal title',
                          footer: PrimaryButton(
                            onPressed: () => Navigator.pop(context, 'ok'),
                            child: const Text('Continue'),
                          ),
                          builder: (_) => const Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: AppSpacing.xxxl,
                            ),
                            child: Text('Modal body'),
                          ),
                        );
                      },
                      child: const Text('Open'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      return result;
    }

    testWidgets('presents a bottom sheet on compact touch/pointer widths', (
      tester,
    ) async {
      final result = await openModal(tester, viewSize: const Size(400, 800));
      await tester.pumpAndSettle();

      final surface = tester.widget<GlassSheetSurface>(
        find.byType(GlassSheetSurface),
      );
      expect(surface.borderRadius, AppRadius.sheetTop);
      expect(
        tester.getBottomLeft(find.byType(GlassSheetSurface)).dy,
        moreOrLessEquals(800),
      );

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(await result, 'ok');
    });

    testWidgets('presents a centred dialog capped at dialogMaxWidth on wide '
        'screens', (tester) async {
      final result = await openModal(tester, viewSize: const Size(1000, 800));
      await tester.pumpAndSettle();

      final surface = tester.widget<GlassSheetSurface>(
        find.byType(GlassSheetSurface),
      );
      expect(surface.borderRadius, AppRadius.xlAll);

      final rect = tester.getRect(find.byType(GlassSheetSurface));
      expect(rect.width, lessThanOrEqualTo(AppSizes.dialogMaxWidth));
      expect(rect.center.dx, moreOrLessEquals(500));
      expect(rect.center.dy, moreOrLessEquals(400));

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(await result, isNull);
    });

    testWidgets('presents a centred dialog on leanback even at compact width', (
      tester,
    ) async {
      await openModal(
        tester,
        viewSize: const Size(500, 800),
        navigationMode: NavigationMode.directional,
      );
      await tester.pumpAndSettle();

      final surface = tester.widget<GlassSheetSurface>(
        find.byType(GlassSheetSurface),
      );
      expect(surface.borderRadius, AppRadius.xlAll);
    });

    testWidgets('with reduced motion, compact sheet finishes without pending '
        'animation frames', (tester) async {
      reduceMotion(tester);

      await openModal(tester, viewSize: const Size(400, 800));
      await tester.pump();
      await tester.pump();
      expect(find.text('Modal title'), findsOneWidget);
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('with reduced motion, wide dialog finishes without pending '
        'animation frames', (tester) async {
      reduceMotion(tester);

      await openModal(tester, viewSize: const Size(1000, 800));
      await tester.pump();
      await tester.pump();
      expect(find.text('Modal title'), findsOneWidget);
      expect(tester.binding.hasScheduledFrame, isFalse);
    });
  });
}
