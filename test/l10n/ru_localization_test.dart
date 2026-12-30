import 'package:filmbuster/domain/models/app_mode.dart';
import 'package:filmbuster/domain/models/watch_providers.dart';
import 'package:filmbuster/domain/repositories/cinema_repository.dart';
import 'package:filmbuster/l10n/l10n.dart';
import 'package:filmbuster/presentation/features/detail/bloc/detail_cubit.dart';
import 'package:filmbuster/presentation/features/detail/widgets/where_to_watch_section.dart';
import 'package:filmbuster/presentation/features/player/models/player_tracks.dart';
import 'package:filmbuster/presentation/features/player/widgets/quality_menu.dart';
import 'package:filmbuster/presentation/features/player/widgets/track_menu.dart';
import 'package:filmbuster/presentation/theme/app_theme.dart';
import 'package:filmbuster/presentation/widgets/app_mode_switch.dart';
import 'package:filmbuster/presentation/widgets/cinema/cinema_consent_modal.dart';
import 'package:filmbuster/presentation/widgets/cinema/connect_server_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_view.dart';

class _FailingProber implements ServerProber {
  @override
  Future<ServerProbeResult> probe(
    Uri baseUrl, {
    void Function(ServerProbeStep step, bool done)? onStep,
    ProbeCancellation? cancellation,
  }) async => const ServerProbeFailure(kind: ServerProbeErrorKind.unreachable);
}

Widget _inRussianApp(Widget child) => MaterialApp(
  locale: const Locale('ru'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  theme: buildAppTheme(),
  home: Scaffold(body: child),
);

void main() {
  testWidgets('the Cinema consent renders full Russian copy without overflow', (
    tester,
  ) async {
    useViewSize(tester, const Size(375, 667));
    useTextScale(tester, 2.0);

    await tester.pumpWidget(
      _inRussianApp(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showCinemaConsentModal(context),
            child: const Text('Cinema'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Cinema'));
    await tester.pumpAndSettle();

    expect(find.text('Перед входом в Cinema'), findsOneWidget);
    expect(find.text('Что делает Cinema'), findsOneWidget);
    expect(find.text('Что смотреть, решаете вы'), findsOneWidget);
    expect(find.text('Остаться в Demo'), findsOneWidget);
    expect(find.text('Понимаю, продолжить'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AppModeSwitch keeps Demo/Cinema labels and uses Russian hints', (
    tester,
  ) async {
    usePhoneView(tester);

    await tester.pumpWidget(
      _inRussianApp(
        Center(
          child: AppModeSwitch(mode: AppMode.demo, onChanged: (_) {}),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Demo'), findsOneWidget);
    expect(find.text('Cinema'), findsOneWidget);
    final semantics = tester.getSemantics(find.text('Demo'));
    expect(semantics.hint, 'Открытые фильмы, работающие офлайн');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'ConnectServerView renders Russian copy and probe error without overflow',
    (tester) async {
      usePhoneView(tester);

      await tester.pumpWidget(
        _inRussianApp(
          ConnectServerView(
            prober: _FailingProber(),
            onConnected: (_, _) {},
            onBackToDemo: () {},
            checklistDelay: Duration.zero,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Подключите сервер'), findsOneWidget);
      expect(find.text('Адрес сервера'), findsOneWidget);
      expect(find.text('Подключить'), findsOneWidget);
      expect(find.text('Вернуться в Demo'), findsOneWidget);

      await tester.enterText(
        find.byType(EditableText),
        'https://media.home.arpa',
      );
      await tester.tap(find.text('Подключить'));
      await tester.pumpAndSettle();

      expect(find.text('Не удаётся связаться с сервером'), findsOneWidget);
      expect(find.text('Попробовать снова'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('the player menus render Russian copy without overflow', (
    tester,
  ) async {
    usePhoneView(tester);

    await tester.pumpWidget(
      _inRussianApp(
        Column(
          children: [
            Expanded(child: BitrateMenu(selected: null, onSelected: (_) {})),
            Expanded(
              child: TrackMenu(
                tracks: const [
                  MediaTrack(id: '1', title: 'Русский'),
                  MediaTrack(id: '2'),
                ],
                selectedId: '1',
                onSelected: (_) {},
                onOffSelected: () {},
              ),
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Авто'), findsOneWidget);
    expect(find.text('1080p (8 Мбит/с)'), findsOneWidget);
    expect(find.text('Выкл.'), findsOneWidget);
    expect(find.text('Дорожка 2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('WhereToWatchSection renders Russian copy without overflow', (
    tester,
  ) async {
    usePhoneView(tester);

    await tester.pumpWidget(
      _inRussianApp(
        SingleChildScrollView(
          child: WhereToWatchSection(
            status: WatchProvidersLoaded(
              WatchProviderResult(
                tmdbId: 550,
                region: 'RU',
                availableRegions: const ['RU', 'US'],
                link: Uri.parse('https://www.themoviedb.org/movie/550/watch'),
                attribution: 'Данные о доступности предоставлены JustWatch',
                stream: const [WatchProviderEntry(providerId: 1, name: 'Kino')],
              ),
            ),
            region: 'RU',
            onRegionChanged: (_) {},
            onRetry: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Где посмотреть'), findsOneWidget);
    expect(find.text('Регион: RU'), findsOneWidget);
    expect(find.text('Подписка'), findsOneWidget);
    expect(find.text('Все варианты на TMDB'), findsNothing);
    expect(find.bySemanticsLabel('Kino'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
