import 'package:filmbuster/l10n/app_localizations.dart';
import 'package:filmbuster/presentation/theme/app_theme.dart';
import 'package:filmbuster/presentation/widgets/adaptive/adaptive_scaffold.dart';
import 'package:filmbuster/presentation/widgets/app_focusable.dart';
import 'package:filmbuster/presentation/widgets/navigation/app_tab.dart';
import 'package:filmbuster/presentation/widgets/navigation/glass_nav_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/inter.dart';
import '../../support/test_view.dart';

const _poster = Key('first-poster');
const _background = Key('background');

Widget _homeLikeBody() => Scaffold(
  backgroundColor: AppColors.transparent,
  body: ColoredBox(
    key: _background,
    color: AppColors.background,
    child: SafeArea(
      child: SizedBox(
        height: 300,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          children: [
            const SizedBox(key: _poster, width: 170, height: 255),
            for (var i = 0; i < 6; i++) const SizedBox(width: 170, height: 255),
          ],
        ),
      ),
    ),
  ),
);

Future<void> _pump(
  WidgetTester tester,
  Size size, {
  required bool leanback,
  Widget? body,
  AppTab currentTab = AppTab.home,
  List<AppTab> tabs = AppTab.defaultTabs,
  Map<AppTab, FocusNode> railFocusNodes = const {},
  Locale locale = const Locale('en'),
}) {
  useViewSize(tester, size);
  return tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: AdaptiveScaffold(
        leanback: leanback,
        body: body ?? _homeLikeBody(),
        currentTab: currentTab,
        tabs: tabs,
        onTap: (_) {},
        railFocusNodes: railFocusNodes,
      ),
    ),
  );
}

void main() {
  setUpAll(loadInter);

  const sizes = {
    'iPad Air 13 portrait': Size(1024, 1366),
    'iPad Air 13 landscape': Size(1366, 1024),
  };

  for (final MapEntry(key: name, value: size) in sizes.entries) {
    testWidgets('content starts right of the leanback rail while the '
        'background runs under it ($name)', (tester) async {
      await _pump(tester, size, leanback: true);
      await tester.pumpAndSettle();

      final rail = tester.getRect(find.byType(GlassNavBar));
      final poster = tester.getRect(find.byKey(_poster));
      expect(
        poster.left,
        greaterThanOrEqualTo(rail.right),
        reason: 'first poster $poster starts under the rail $rail',
      );
      expect(
        poster.left,
        AdaptiveScaffold.leanbackContentInset + AppSpacing.xl,
      );
      expect(tester.getRect(find.byKey(_background)).left, 0);
      expect(tester.takeException(), isNull);
    });
  }

  group('leanback layout at 1440 x 900', () {
    const desktop = Size(1440, 900);

    testWidgets('a full-bleed row clipped at the content edge keeps a gap '
        'after the rail', (tester) async {
      const row = Key('full-bleed-row');
      await _pump(
        tester,
        desktop,
        leanback: true,
        body: const SafeArea(
          child: ClipRect(
            child: SizedBox(key: row, height: 400, width: double.infinity),
          ),
        ),
      );

      final rail = tester.getRect(find.byType(GlassNavBar));
      final content = tester.getRect(find.byKey(row));
      expect(
        content.left - rail.right,
        greaterThanOrEqualTo(AppSpacing.lg),
        reason: 'content $content is flush with the rail $rail',
      );
    });

    testWidgets('the rail keeps its place and size while focused', (
      tester,
    ) async {
      final home = FocusNode();
      addTearDown(home.dispose);
      await _pump(
        tester,
        desktop,
        leanback: true,
        railFocusNodes: {AppTab.home: home},
        body: const SizedBox.expand(),
      );
      final resting = tester.getRect(find.byType(GlassNavBar));

      home.requestFocus();
      await tester.pumpAndSettle();

      expect(tester.getRect(find.byType(GlassNavBar)), resting);
    });

    testWidgets('passes custom tabs through to the rail with full-size items', (
      tester,
    ) async {
      await _pump(
        tester,
        desktop,
        leanback: true,
        tabs: AppTab.values,
        body: const SizedBox.expand(),
      );

      final items = find.descendant(
        of: find.byType(GlassNavBar),
        matching: find.byType(AppFocusable),
      );
      expect(items, findsNWidgets(AppTab.values.length));
      for (final item in items.evaluate()) {
        final size = tester.getSize(find.byWidget(item.widget));
        expect(size.width, greaterThanOrEqualTo(kMinInteractiveDimension));
        expect(size.height, greaterThanOrEqualTo(kMinInteractiveDimension));
      }
    });
  });

  testWidgets('touch layout keeps the body edge to edge', (tester) async {
    await _pump(tester, const Size(390, 844), leanback: false);
    await tester.pumpAndSettle();

    expect(tester.getRect(find.byKey(_poster)).left, AppSpacing.xl);
  });

  testWidgets('touch layout reports the bottom bar to the body as bottom '
      'padding', (tester) async {
    const screen = Size(390, 844);
    const homeIndicator = 34.0;
    tester.view.padding = const FakeViewPadding(bottom: homeIndicator);
    addTearDown(tester.view.resetPadding);
    late EdgeInsets bodyPadding;
    await _pump(
      tester,
      screen,
      leanback: false,
      body: Builder(
        builder: (context) {
          bodyPadding = MediaQuery.paddingOf(context);
          return const SizedBox.expand();
        },
      ),
    );

    final bar = tester.getRect(find.byType(GlassNavBar));
    expect(
      bodyPadding.bottom,
      greaterThanOrEqualTo(screen.height - bar.top + AppSpacing.sm),
    );
    expect(bar.bottom, lessThan(screen.height - homeIndicator));
  });

  testWidgets('leanback layout keeps the body off the bottom edge of the '
      'screen', (tester) async {
    const screen = Size(1280, 800);
    late EdgeInsets bodyPadding;
    await _pump(
      tester,
      screen,
      leanback: true,
      body: Builder(
        builder: (context) {
          bodyPadding = MediaQuery.paddingOf(context);
          return const SizedBox.expand();
        },
      ),
    );

    expect(bodyPadding.bottom, AppSpacing.giant);
  });

  testWidgets('the touch bar is as tall as GlassNavBar.barHeight', (
    tester,
  ) async {
    await _pump(tester, const Size(390, 844), leanback: false);

    expect(
      tester.getSize(find.byType(GlassNavBar)).height,
      GlassNavBar.barHeight,
    );
  });

  testWidgets('the touch bottom bar keeps its phone width on a wide screen', (
    tester,
  ) async {
    Future<Rect> barAt(double width) async {
      await _pump(
        tester,
        Size(width, 1024),
        leanback: false,
        body: const SizedBox.expand(),
      );
      return tester.getRect(find.byType(GlassNavBar));
    }

    final phone = await barAt(390);
    final tablet = await barAt(1366);

    expect(tablet.width, phone.width);
    expect(tablet.center.dx, moreOrLessEquals(1366 / 2));
  });

  for (final locale in AppLocalizations.supportedLocales) {
    for (final width in [320.0, 360.0, 390.0]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('the touch bottom bar fits a ${width.toInt()} dp phone at '
            'text size $scale (${locale.languageCode})', (tester) async {
          useTextScale(tester, scale);
          await _pump(
            tester,
            Size(width, 640),
            leanback: false,
            locale: locale,
            body: const SizedBox.expand(),
          );
          await tester.pump();

          expect(tester.takeException(), isNull);
          final bar = tester.getRect(find.byType(GlassNavBar));
          expect(bar.left, greaterThanOrEqualTo(0));
          expect(bar.right, lessThanOrEqualTo(width));
        });
      }
    }
  }

  testWidgets(
    'the touch bottom bar is not rebuilt while the keyboard slides in',
    (tester) async {
      var barBuilds = 0;
      debugOnRebuildDirtyWidget = (element, _) {
        if (element.widget is GlassNavBar) barBuilds++;
      };
      addTearDown(() => debugOnRebuildDirtyWidget = null);
      await _pump(
        tester,
        const Size(390, 844),
        leanback: false,
        body: const SizedBox.expand(),
      );
      barBuilds = 0;

      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await tester.pump();

      expect(barBuilds, 0);
    },
  );

  group('leanback rail', () {
    Future<({Map<AppTab, FocusNode> rail, List<FocusNode> content})>
    pumpLeanback(WidgetTester tester, {AppTab currentTab = AppTab.home}) async {
      final rail = {
        for (final tab in AppTab.defaultTabs)
          tab: FocusNode(debugLabel: tab.name),
      };
      final content = [
        for (final label in ['a', 'b', 'c']) FocusNode(debugLabel: label),
      ];
      addTearDown(() {
        for (final node in [...rail.values, ...content]) {
          node.dispose();
        }
      });
      await _pump(
        tester,
        const Size(1366, 1024),
        leanback: true,
        currentTab: currentTab,
        railFocusNodes: rail,
        body: SafeArea(
          child: Row(
            children: [
              for (final node in content)
                Focus(
                  focusNode: node,
                  child: const SizedBox.square(dimension: 100),
                ),
            ],
          ),
        ),
      );
      return (rail: rail, content: content);
    }

    testWidgets('Left moves to the previous item in the content', (
      tester,
    ) async {
      final (:rail, :content) = await pumpLeanback(tester);
      content[2].requestFocus();
      await tester.pump();

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();

      expect(content[1].hasPrimaryFocus, isTrue);
    });

    for (final tab in AppTab.defaultTabs) {
      testWidgets(
        'Left from the first item focuses ${tab.name}, the current tab',
        (tester) async {
          final (:rail, :content) = await pumpLeanback(tester, currentTab: tab);
          content[0].requestFocus();
          await tester.pump();

          await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
          await tester.pump();

          expect(rail[tab]!.hasPrimaryFocus, isTrue);
        },
      );
    }

    testWidgets('Down and Up move between Home and Search', (tester) async {
      final (:rail, :content) = await pumpLeanback(tester);
      rail[AppTab.home]!.requestFocus();
      await tester.pump();

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(rail[AppTab.search]!.hasPrimaryFocus, isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump();
      expect(rail[AppTab.home]!.hasPrimaryFocus, isTrue);
    });
  });

  group('touch bottom bar minimizes on vertical scroll', () {
    testWidgets(
      'collapses lower without labels on scroll down and expands on scroll up',
      (tester) async {
        await _pump(
          tester,
          const Size(390, 844),
          leanback: false,
          body: ListView.builder(
            itemCount: 40,
            itemBuilder: (_, i) => SizedBox(height: 80, child: Text('Row $i')),
          ),
        );
        await tester.pumpAndSettle();

        final expanded = tester.getRect(find.byType(GlassNavBar));
        expect(find.text('Home'), findsOneWidget);

        await tester.drag(find.byType(ListView), const Offset(0, -160));
        await tester.pumpAndSettle();

        final minimized = tester.getRect(find.byType(GlassNavBar));
        expect(minimized.height, lessThan(expanded.height));
        expect(minimized.bottom, greaterThan(expanded.bottom));
        expect(find.text('Home'), findsNothing);

        await tester.drag(find.byType(ListView), const Offset(0, 120));
        await tester.pumpAndSettle();

        final restored = tester.getRect(find.byType(GlassNavBar));
        expect(restored.height, expanded.height);
        expect(find.text('Home'), findsOneWidget);
      },
    );

    testWidgets('horizontal scrolling does not minimize the bottom bar', (
      tester,
    ) async {
      await _pump(tester, const Size(390, 844), leanback: false);
      await tester.pumpAndSettle();

      final before = tester.getRect(find.byType(GlassNavBar));
      await tester.drag(find.byType(ListView), const Offset(-200, 0));
      await tester.pumpAndSettle();

      expect(tester.getRect(find.byType(GlassNavBar)), before);
      expect(find.text('Home'), findsOneWidget);
    });
  });
}
