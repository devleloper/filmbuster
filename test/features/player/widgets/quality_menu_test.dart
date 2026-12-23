import 'package:filmbuster/domain/models/player_source.dart';
import 'package:filmbuster/l10n/app_localizations_en.dart';
import 'package:filmbuster/l10n/l10n.dart';
import 'package:filmbuster/presentation/features/player/widgets/quality_menu.dart';
import 'package:filmbuster/presentation/widgets/selectable_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/app.dart';
import '../../../support/focus.dart';

const _sources = [
  PlayerSource(url: 'https://example.org/movie-1080.mp4', label: '1080p'),
  PlayerSource(url: 'https://example.org/movie-720.mp4', label: '720p'),
];

/// Pushes [menu] as a route, so choosing an option has something to close.
Future<void> _open(WidgetTester tester, Widget menu) async {
  await tester.pumpWidget(inApp(const SizedBox.expand()));
  final navigator = tester.state<NavigatorState>(find.byType(Navigator));
  navigator.push(
    MaterialPageRoute<void>(builder: (_) => Material(child: menu)),
  );
  await tester.pumpAndSettle();
}

Finder _row(String title) =>
    find.ancestor(of: find.text(title), matching: find.byType(SelectableRow));

Finder _checkMarkOf(String title) =>
    find.descendant(of: _row(title), matching: find.byIcon(Icons.check));

void main() {
  group('sources', () {
    testWidgets('the current one carries the only check mark and the focus', (
      tester,
    ) async {
      await _open(
        tester,
        QualityMenu(
          sources: _sources,
          current: _sources.last,
          onSelected: (_) {},
        ),
      );

      expect(find.byIcon(Icons.check), findsOneWidget);
      expect(_checkMarkOf('720p'), findsOneWidget);
      expect(focusIsIn(_row('720p')), isTrue);
    });

    testWidgets('a screen reader hears which one is chosen', (tester) async {
      await _open(
        tester,
        QualityMenu(
          sources: _sources,
          current: _sources.last,
          onSelected: (_) {},
        ),
      );

      expect(
        find.semantics.byLabel('720p').evaluate().single,
        isSemantics(
          hasCheckedState: true,
          isChecked: true,
          isInMutuallyExclusiveGroup: true,
          hasTapAction: true,
        ),
      );
      expect(
        find.semantics.byLabel('1080p').evaluate().single,
        isSemantics(hasCheckedState: true, isChecked: false),
      );
    });

    testWidgets('choosing one closes the menu and reports it', (tester) async {
      final picked = <PlayerSource>[];
      await _open(
        tester,
        QualityMenu(
          sources: _sources,
          current: _sources.first,
          onSelected: picked.add,
        ),
      );

      await tester.tap(find.text('720p'));
      await tester.pumpAndSettle();

      expect(picked, [_sources.last]);
      expect(find.byType(QualityMenu), findsNothing);
    });
  });

  testWidgets('a source shows its file size where that is known', (
    tester,
  ) async {
    await _open(
      tester,
      QualityMenu(
        sources: _sources,
        sizes: {_sources.first.url: 239000000},
        current: _sources.last,
        onSelected: (_) {},
      ),
    );

    final size = AppLocalizationsEn().fileSize(239000000);
    expect(
      find.descendant(of: _row('1080p'), matching: find.text(size)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: _row('720p'), matching: find.byType(Text)),
      findsOneWidget,
    );
  });

  group('bitrate caps', () {
    testWidgets('are named by resolution and rate, Auto first', (tester) async {
      await _open(tester, BitrateMenu(selected: null, onSelected: (_) {}));

      final titles = [
        for (final row in tester.widgetList<SelectableRow>(
          find.byType(SelectableRow),
        ))
          row.title,
      ];
      expect(titles, [
        'Auto',
        '1080p (8 Mbps)',
        '720p (4 Mbps)',
        '480p (1.5 Mbps)',
      ]);
      expect(_checkMarkOf('Auto'), findsOneWidget);
    });

    testWidgets('choosing one closes the menu and reports the cap', (
      tester,
    ) async {
      final picked = <int?>[];
      await _open(tester, BitrateMenu(selected: null, onSelected: picked.add));

      await tester.tap(find.text('720p (4 Mbps)'));
      await tester.pumpAndSettle();

      expect(picked, [4000000]);
      expect(find.byType(BitrateMenu), findsNothing);
    });

    testWidgets('choosing Auto lifts the cap', (tester) async {
      final picked = <int?>[];
      await _open(
        tester,
        BitrateMenu(selected: 4000000, onSelected: picked.add),
      );
      expect(_checkMarkOf('720p (4 Mbps)'), findsOneWidget);

      await tester.tap(find.text('Auto'));
      await tester.pumpAndSettle();

      expect(picked, [null]);
    });

    test('a cap outside the list reads as Auto', () {
      expect(bitrateLabel(AppLocalizationsEn(), 3000000), 'Auto');
    });
  });
}
