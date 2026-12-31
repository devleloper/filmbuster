import 'package:filmbuster/presentation/theme/app_theme.dart';
import 'package:filmbuster/presentation/widgets/navigation/app_tab.dart';
import 'package:filmbuster/presentation/widgets/navigation/glass_nav_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/app.dart';
import '../../support/focus.dart';
import '../../support/inter.dart';
import '../../support/test_view.dart';

/// Containers that draw something visible inside the item labelled [label].
Finder _marksIn(String label, bool Function(Container) test) => find.descendant(
  of: find.bySemanticsLabel(label),
  matching: find.byWidgetPredicate((w) => w is Container && test(w)),
);

void main() {
  setUpAll(loadInter);

  final layouts = {
    'bar': (AppTab current, ValueChanged<AppTab> onTap) =>
        GlassNavBar(currentTab: current, onTap: onTap),
    'rail': (AppTab current, ValueChanged<AppTab> onTap) =>
        GlassNavBar.rail(currentTab: current, onTap: onTap),
  };
  for (final MapEntry(key: layout, value: build) in layouts.entries) {
    group('the $layout', () {
      testWidgets('labels its tabs and marks the active one', (tester) async {
        await tester.pumpWidget(
          inApp(Center(child: build(AppTab.home, (_) {}))),
        );

        expect(
          tester.getSemantics(find.bySemanticsLabel('Home')),
          isSemantics(isButton: true, hasSelectedState: true, isSelected: true),
        );
        expect(
          tester.getSemantics(find.bySemanticsLabel('Search')),
          isSemantics(isButton: true, isSelected: false),
        );
      });

      testWidgets('switches tabs by tap and by keyboard', (tester) async {
        final tapped = <AppTab>[];
        await tester.pumpWidget(
          inApp(Center(child: build(AppTab.home, tapped.add))),
        );

        await tester.tap(find.bySemanticsLabel('Search'));
        await pressTab(tester, 2);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);

        expect(tapped, [AppTab.search, AppTab.search]);
      });

      testWidgets('gives every tab a 48 dp target', (tester) async {
        await tester.pumpWidget(
          inApp(Center(child: build(AppTab.search, (_) {}))),
        );

        for (final label in ['Home', 'Search']) {
          final size = tester.getSize(find.bySemanticsLabel(label));
          expect(size.width, greaterThanOrEqualTo(kMinInteractiveDimension));
          expect(size.height, greaterThanOrEqualTo(kMinInteractiveDimension));
        }
      });

      testWidgets('centres its tabs', (tester) async {
        await tester.pumpWidget(
          inApp(Center(child: build(AppTab.home, (_) {}))),
        );

        final panel = tester.getRect(find.byType(GlassNavBar));
        final first = tester.getRect(find.bySemanticsLabel('Home'));
        final last = tester.getRect(find.bySemanticsLabel('Settings'));
        expect(first.left - panel.left, panel.right - last.right);
        expect(first.top - panel.top, panel.bottom - last.bottom);
      });
    });
  }

  testWidgets('the bar puts a pill behind the active tab only', (tester) async {
    await tester.pumpWidget(
      inApp(
        Center(
          child: GlassNavBar(currentTab: AppTab.search, onTap: (_) {}),
        ),
      ),
    );

    bool isPill(Container container) =>
        (container.decoration as BoxDecoration?)?.color ==
        AppColors.selectedFill;
    expect(_marksIn('Search', isPill), findsOneWidget);
    expect(_marksIn('Home', isPill), findsNothing);
  });

  testWidgets('the rail puts a yellow mark beside the active tab only', (
    tester,
  ) async {
    await tester.pumpWidget(
      inApp(
        Center(
          child: GlassNavBar.rail(currentTab: AppTab.search, onTap: (_) {}),
        ),
      ),
    );

    Finder markIn(String label) => find.descendant(
      of: find.bySemanticsLabel(label),
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            (widget.decoration as BoxDecoration).color == AppColors.accent,
      ),
    );
    expect(markIn('Search'), findsOneWidget);
    expect(markIn('Home'), findsNothing);
  });

  testWidgets('shows only the given tabs', (tester) async {
    await tester.pumpWidget(
      inApp(
        Center(
          child: GlassNavBar(
            currentTab: AppTab.home,
            tabs: const [AppTab.home],
            onTap: (_) {},
          ),
        ),
      ),
    );

    expect(find.bySemanticsLabel('Home'), findsOneWidget);
    expect(find.bySemanticsLabel('Search'), findsNothing);
  });

  testWidgets('the bar shows its active label in full at double text size', (
    tester,
  ) async {
    await expectFitsCompactPhoneAtDoubleText(
      tester,
      inApp(
        Center(
          child: GlassNavBar(currentTab: AppTab.home, onTap: (_) {}),
        ),
      ),
    );

    final panel = tester.getRect(find.byType(GlassNavBar));
    final text = tester.getRect(find.text('Home'));
    expect(panel.expandToInclude(text), panel);
    for (final label in [
      'Home',
      'Search',
      'Favorites',
      'History',
      'Settings',
    ]) {
      final item = tester.getRect(find.bySemanticsLabel(label));
      expect(panel.expandToInclude(item), panel, reason: label);
    }
  });

  testWidgets('minimized bar centres 38x38 icons with equal pill margins', (
    tester,
  ) async {
    await tester.pumpWidget(
      inApp(
        Center(
          child: GlassNavBar(
            currentTab: AppTab.home,
            minimized: true,
            onTap: (_) {},
          ),
        ),
      ),
    );

    final panel = tester.getRect(find.byType(GlassNavBar));
    final first = tester.getRect(find.bySemanticsLabel('Home'));
    final last = tester.getRect(find.bySemanticsLabel('Settings'));

    for (final label in [
      'Home',
      'Search',
      'Favorites',
      'History',
      'Settings',
    ]) {
      final tabFinder = find.bySemanticsLabel(label);
      final item = tester.getRect(tabFinder);
      expect(item.width, closeTo(38, 0.1), reason: '$label width');
      expect(item.height, closeTo(38, 0.1), reason: '$label height');

      final icon = tester.getRect(
        find.descendant(of: tabFinder, matching: find.byType(Icon)),
      );
      expect(icon.center.dx, closeTo(item.center.dx, 0.1), reason: '$label dx');
      expect(icon.center.dy, closeTo(item.center.dy, 0.1), reason: '$label dy');
    }

    final leftInset = first.left - panel.left;
    final rightInset = panel.right - last.right;
    final topInset = first.top - panel.top;
    final bottomInset = panel.bottom - first.bottom;
    expect(leftInset, closeTo(4, 0.1));
    expect(rightInset, closeTo(leftInset, 0.1));
    expect(topInset, closeTo(leftInset, 0.1));
    expect(bottomInset, closeTo(leftInset, 0.1));
  });
}
