import 'dart:async';

import 'package:filmbuster/l10n/l10n.dart';
import 'package:filmbuster/presentation/features/search/services/voice_search_service.dart';
import 'package:filmbuster/presentation/features/search/widgets/voice_search_sheet.dart';
import 'package:filmbuster/presentation/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/inter.dart';
import '../../../support/test_view.dart';

class _UnavailableVoiceEngine implements VoiceSearchEngine {
  final _ctrl = StreamController<VoiceSearchSnapshot>.broadcast();

  @override
  Stream<VoiceSearchSnapshot> get updates => _ctrl.stream;

  @override
  Future<bool> isAvailable() async => false;

  @override
  Future<void> start({required VoiceLocale locale}) async {
    _ctrl.add(
      VoiceSearchSnapshot(
        status: VoiceSearchStatus.unavailable,
        locale: locale,
      ),
    );
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> cancel() async {}

  @override
  Future<void> dispose() => _ctrl.close();
}

void main() {
  setUpAll(loadInter);

  for (final size in const [Size(320, 640), Size(390, 844)]) {
    testWidgets(
      'Russian voice search dialog fits ${size.width.toInt()}x${size.height.toInt()} without overflow',
      (tester) async {
        useViewSize(tester, size);
        final engine = _UnavailableVoiceEngine();
        addTearDown(engine.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: buildAppTheme(),
            locale: const Locale('ru'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () =>
                      showVoiceSearchSheet(context, engine: engine),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();

        expect(find.text('Голосовой поиск'), findsOneWidget);
        expect(find.text('RU'), findsOneWidget);
        expect(find.text('EN'), findsOneWidget);
        expect(find.byType(EditableText), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
