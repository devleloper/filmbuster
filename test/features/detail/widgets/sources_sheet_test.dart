import 'package:filmbuster/domain/models/content_license.dart';
import 'package:filmbuster/domain/models/movie_source.dart';
import 'package:filmbuster/l10n/app_localizations.dart';
import 'package:filmbuster/presentation/features/detail/widgets/sources_sheet.dart';
import 'package:filmbuster/presentation/theme/app_theme.dart';
import 'package:filmbuster/presentation/widgets/selectable_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/focus.dart';
import '../../../support/inter.dart';
import '../../../support/recording_url_launcher.dart';
import '../../../support/test_view.dart';

MovieSource _source(
  String quality, {
  String provider = 'Open movies',
  String attribution = '© Blender Foundation',
  int? sizeBytes,
  SourceKind kind = SourceKind.direct,
  SourceDelivery delivery = SourceDelivery.progressive,
}) => MovieSource(
  id: '$provider-$attribution-$quality',
  providerName: provider,
  kind: kind,
  url: Uri.parse('https://media.example.org/sintel-$quality.mp4'),
  quality: quality,
  mimeType: 'video/mp4',
  sizeBytes: sizeBytes,
  delivery: delivery,
  license: ContentLicense(
    spdxId: 'CC-BY-3.0',
    name: 'CC BY 3.0',
    url: Uri.parse('https://creativecommons.org/licenses/by/3.0/'),
  ),
  attribution: attribution,
  sourcePageUrl: Uri.parse('https://durian.blender.org/'),
);

final _fullHd = _source('1080p', sizeBytes: 1536000000);
final _hd = _source('720p', sizeBytes: 239096915);

/// The heading above the variants of one release.
Finder _release(String provider) =>
    find.textContaining(RegExp('Sintel.*$provider'));

Finder _row(String quality) => find.widgetWithText(SelectableRow, quality);

void _expectMarked(WidgetTester tester, String quality) {
  final marked = tester
      .widgetList<SelectableRow>(find.byType(SelectableRow))
      .where((row) => row.isSelected);
  expect(marked.map((row) => row.title), [quality]);
}

void main() {
  late List<MovieSource?> answers;

  setUpAll(loadInter);
  setUp(() => answers = []);

  Future<void> openSheet(
    WidgetTester tester, {
    required List<MovieSource> sources,
    MovieSource? initialSource,
    Size size = referencePhone,
    Locale locale = const Locale('en'),
  }) async {
    useViewSize(tester, size);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => answers.add(
              await showSourcesSheet(
                context,
                filmTitle: 'Sintel',
                sources: sources,
                initialSource: initialSource,
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'variants of one release share the provider, licence and credit',
    (tester) async {
      await openSheet(tester, sources: [_fullHd, _hd]);

      expect(_row('1080p'), findsOneWidget);
      expect(_row('720p'), findsOneWidget);
      expect(_release('Open movies'), findsOneWidget);
      expect(find.text('CC BY 3.0'), findsOneWidget);
      expect(find.text('© Blender Foundation'), findsOneWidget);
      expect(find.text('durian.blender.org'), findsOneWidget);
    },
  );

  testWidgets('releases with different credits stay apart', (tester) async {
    await openSheet(
      tester,
      sources: [
        _fullHd,
        _source('720p', attribution: '© Another Studio'),
      ],
    );

    expect(_release('Open movies'), findsNWidgets(2));
    expect(find.text('CC BY 3.0'), findsNWidgets(2));
    final credit = tester.getTopLeft(find.text('© Blender Foundation')).dy;
    final otherCredit = tester.getTopLeft(find.text('© Another Studio')).dy;
    expect(tester.getTopLeft(_row('1080p')).dy, lessThan(credit));
    expect(
      tester.getTopLeft(_row('720p')).dy,
      allOf(greaterThan(credit), lessThan(otherCredit)),
    );
  });

  testWidgets('a row tells the size and whether the film is converted', (
    tester,
  ) async {
    await openSheet(
      tester,
      sources: [
        _fullHd,
        _hd,
        _source(
          '480p',
          sizeBytes: 119976502,
          kind: SourceKind.stream,
          delivery: SourceDelivery.hls,
        ),
      ],
    );

    expect(find.text('1.5 GB'), findsOneWidget);
    expect(find.text('239 MB'), findsOneWidget);
    expect(
      find.descendant(of: _row('480p'), matching: find.text('120 MB')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: _row('480p'),
        matching: find.text('Converted for this device'),
      ),
      findsOneWidget,
    );
    expect(find.text('Converted for this device'), findsOneWidget);
  });

  testWidgets('a source of unknown size shows none', (tester) async {
    await openSheet(tester, sources: [_source('1080p')]);

    expect(find.textContaining('MB'), findsNothing);
    expect(find.textContaining('GB'), findsNothing);
  });

  testWidgets('sizes are written in the language of the app', (tester) async {
    await openSheet(
      tester,
      sources: [_fullHd, _hd],
      locale: const Locale('ru'),
    );

    expect(find.text('1,5 ГБ'), findsOneWidget);
    expect(find.text('239 МБ'), findsOneWidget);
  });

  testWidgets('choosing a row only marks it, Play returns it', (tester) async {
    await openSheet(tester, sources: [_fullHd, _hd]);
    _expectMarked(tester, '1080p');

    await tester.tap(_row('720p'));
    await tester.pumpAndSettle();
    _expectMarked(tester, '720p');
    expect(answers, isEmpty);

    await tester.tap(find.text('Play'));
    await tester.pumpAndSettle();
    expect(answers, [_hd]);
  });

  testWidgets('Play returns the source that was marked at first', (
    tester,
  ) async {
    await openSheet(tester, sources: [_fullHd, _hd], initialSource: _hd);

    await tester.tap(find.text('Play'));
    await tester.pumpAndSettle();

    expect(answers, [_hd]);
  });

  testWidgets('closing returns nothing, whatever is marked', (tester) async {
    await openSheet(tester, sources: [_fullHd, _hd]);
    await tester.tap(_row('720p'));
    await tester.pump();

    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pumpAndSettle();

    expect(answers, [null]);
    expect(find.byType(SelectableRow), findsNothing);
  });

  testWidgets('the keyboard starts on the marked row and moves the mark', (
    tester,
  ) async {
    useKeyboardHighlight();
    await openSheet(
      tester,
      sources: [_fullHd, _hd, _source('480p')],
      initialSource: _hd,
    );
    expect(focusIsIn(_row('720p')), isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(focusIsIn(_row('480p')), isTrue);
    _expectMarked(tester, '480p');
    expect(answers, isEmpty);
  });

  testWidgets('screen readers hear which row is chosen', (tester) async {
    await openSheet(tester, sources: [_fullHd, _hd]);

    expect(
      tester.getSemantics(find.bySemanticsLabel('1080p\n1.5 GB')),
      isSemantics(
        hasCheckedState: true,
        isChecked: true,
        isInMutuallyExclusiveGroup: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('720p\n239 MB')),
      isSemantics(hasCheckedState: true, isChecked: false),
    );
  });

  testWidgets('the licence and the source page open outside the app', (
    tester,
  ) async {
    final launcher = useRecordingUrlLauncher();
    await openSheet(tester, sources: [_fullHd, _hd]);

    await tester.tap(find.bySemanticsLabel('License: CC BY 3.0'));
    await tester.tap(find.bySemanticsLabel('Source: durian.blender.org'));
    await tester.pump();

    expect(launcher.launched, [_fullHd.license.url, _fullHd.sourcePageUrl]);
    expect(answers, isEmpty);
  });

  for (final (name, size) in [
    ('the narrowest phone', compactPhone),
    ('a desktop', const Size(1280, 800)),
  ]) {
    testWidgets('at double text size Play stays in reach on $name', (
      tester,
    ) async {
      useTextScale(tester, 2);

      await openSheet(
        tester,
        size: size,
        sources: [
          for (final quality in ['2160p', '1080p', '720p', '480p'])
            _source(quality, sizeBytes: 900000000),
        ],
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Play').hitTestable(), findsOneWidget);
    });
  }
}
