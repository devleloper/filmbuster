import 'package:filmbuster/presentation/theme/app_theme.dart';
import 'package:filmbuster/presentation/widgets/app_buttons.dart';
import 'package:filmbuster/presentation/widgets/app_icon_button.dart';
import 'package:filmbuster/presentation/widgets/glass_sheet.dart';
import 'package:filmbuster/presentation/widgets/glass_surface.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app.dart';
import '../support/inter.dart';
import '../support/test_view.dart';

const _phone = Size(400, 800);
const _desktop = Size(1000, 800);

void main() {
  setUpAll(loadInter);

  group('GlassSheet', () {
    testWidgets('shows its title above the content on the frosted surface', (
      tester,
    ) async {
      await tester.pumpWidget(
        inApp(
          const Center(
            child: GlassSheet(title: 'Quality', child: Text('Auto')),
          ),
        ),
      );

      expect(
        find.descendant(
          of: find.byType(GlassSurface),
          matching: find.text('Quality'),
        ),
        findsOneWidget,
      );
      expect(
        tester.getTopLeft(find.text('Quality')).dy,
        lessThan(tester.getTopLeft(find.text('Auto')).dy),
      );
    });

    testWidgets('announces its title as a heading and names the close '
        'button', (tester) async {
      var closed = 0;
      await tester.pumpWidget(
        inApp(
          Center(
            child: GlassSheet(
              title: 'Quality',
              onClose: () => closed++,
              child: const Text('Auto'),
            ),
          ),
        ),
      );

      expect(
        tester.getSemantics(find.text('Quality')),
        isSemantics(label: 'Quality', isHeader: true),
      );
      await tester.tap(find.bySemanticsLabel('Close'));
      expect(closed, 1);
    });
  });

  group('showGlassModal', () {
    late Future<String?> result;

    Future<void> openModal(
      WidgetTester tester, {
      required Size viewSize,
      NavigationMode navigationMode = NavigationMode.traditional,
      Widget body = const Text('Modal body'),
    }) async {
      useViewSize(tester, viewSize);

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
                          builder: (_) => body,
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
    }

    Rect surfaceRect(WidgetTester tester) =>
        tester.getRect(find.byType(GlassSurface));

    testWidgets('presents a bottom sheet on a phone', (tester) async {
      await openModal(tester, viewSize: _phone);
      await tester.pumpAndSettle();

      final surface = tester.widget<GlassSurface>(find.byType(GlassSurface));
      expect(surface.borderRadius, AppRadius.sheetTop);
      expect(surfaceRect(tester).bottom, moreOrLessEquals(800));
      expect(surfaceRect(tester).width, 400);

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(await result, 'ok');
    });

    testWidgets('presents a centred dialog capped at dialogMaxWidth on wide '
        'screens', (tester) async {
      await openModal(tester, viewSize: _desktop);
      await tester.pumpAndSettle();

      final surface = tester.widget<GlassSurface>(find.byType(GlassSurface));
      expect(surface.borderRadius, AppRadius.sheetAll);

      final rect = surfaceRect(tester);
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

      expect(
        surfaceRect(tester).center,
        offsetMoreOrLessEquals(const Offset(250, 400)),
      );
    });

    for (final (name, size) in [('sheet', _phone), ('dialog', _desktop)]) {
      testWidgets('the close button dismisses the $name', (tester) async {
        await openModal(tester, viewSize: size);
        await tester.pumpAndSettle();

        await tester.tap(find.byType(AppIconButton));
        await tester.pumpAndSettle();

        expect(find.text('Modal title'), findsNothing);
        expect(await result, isNull);
      });

      testWidgets('a tap outside dismisses the $name', (tester) async {
        await openModal(tester, viewSize: size);
        await tester.pumpAndSettle();

        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle();

        expect(await result, isNull);
      });

      testWidgets('the $name fits short content and caps tall content with '
          'the footer in reach', (tester) async {
        await openModal(tester, viewSize: size);
        await tester.pumpAndSettle();
        expect(surfaceRect(tester).height, lessThan(size.height * 0.55));
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        await openModal(
          tester,
          viewSize: size,
          body: SingleChildScrollView(
            child: Column(
              children: [for (var i = 0; i < 80; i++) Text('Line $i')],
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          surfaceRect(tester).height,
          lessThanOrEqualTo(size.height * AppSizes.modalMaxHeightFactor),
        );
        expect(find.text('Continue').hitTestable(), findsOneWidget);
      });

      testWidgets('the $name moves above the keyboard', (tester) async {
        await openModal(tester, viewSize: size);
        await tester.pumpAndSettle();

        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        addTearDown(tester.view.resetViewInsets);
        await tester.pumpAndSettle();

        expect(surfaceRect(tester).bottom, lessThanOrEqualTo(500));
        expect(tester.takeException(), isNull);
      });

      testWidgets('with reduced motion the $name only fades in, briefly', (
        tester,
      ) async {
        reduceMotion(tester);

        await openModal(tester, viewSize: size);
        await tester.pump();
        await tester.pump(AppDurations.instant);
        await tester.pump();

        expect(find.text('Modal title'), findsOneWidget);
        expect(tester.binding.hasScheduledFrame, isFalse);
      });
    }

    testWidgets('a swipe down dismisses the sheet', (tester) async {
      await openModal(tester, viewSize: _phone);
      await tester.pumpAndSettle();

      await tester.fling(find.text('Modal title'), const Offset(0, 300), 1500);
      await tester.pumpAndSettle();

      expect(await result, isNull);
    });

    testWidgets('with reduced motion the dialog does not grow', (tester) async {
      reduceMotion(tester);

      await openModal(tester, viewSize: _desktop);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));

      expect(
        find.ancestor(
          of: find.byType(GlassSurface),
          matching: find.byType(ScaleTransition),
        ),
        findsNothing,
      );
      await tester.pumpAndSettle();
    });
  });
}
