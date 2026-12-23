import 'dart:async';

import 'package:filmbuster/domain/models/tmdb_movie.dart';
import 'package:filmbuster/domain/repositories/movie_repository.dart';
import 'package:filmbuster/l10n/app_localizations.dart';
import 'package:filmbuster/presentation/features/search/bloc/search_cubit.dart';
import 'package:filmbuster/presentation/features/search/layouts/search_layout.dart';
import 'package:filmbuster/presentation/features/search/services/voice_search_service.dart';
import 'package:filmbuster/presentation/features/search/widgets/virtual_keyboard.dart';
import 'package:filmbuster/presentation/features/search/widgets/voice_search_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeVoiceEngine implements VoiceSearchEngine {
  final StreamController<VoiceSearchSnapshot> _ctrl =
      StreamController<VoiceSearchSnapshot>.broadcast();
  final List<VoiceLocale> startedLocales = [];
  bool stopped = false;
  bool cancelled = false;

  void emit(VoiceSearchSnapshot snapshot) => _ctrl.add(snapshot);

  @override
  Stream<VoiceSearchSnapshot> get updates => _ctrl.stream;

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<void> start({required VoiceLocale locale}) async {
    startedLocales.add(locale);
  }

  @override
  Future<void> stop() async {
    stopped = true;
  }

  @override
  Future<void> cancel() async {
    cancelled = true;
  }

  @override
  Future<void> dispose() => _ctrl.close();
}

class _FakeMovieRepo implements MovieRepository {
  final List<String> queries = [];

  @override
  Future<List<TmdbMovie>> getPopular() async => const [];

  @override
  Future<List<TmdbMovie>> getTopRated() async => const [];

  @override
  Future<List<TmdbMovie>> getTrending() async => const [];

  @override
  Future<Never> getDetails(int tmdbId) => throw UnimplementedError();

  @override
  Future<List<TmdbMovie>> search(String query) async {
    queries.add(query);
    if (query == 'интерстеллар') {
      return const [TmdbMovie(id: 157336, title: 'Интерстеллар')];
    }
    return const [];
  }
}

Widget _wrap(
  Widget child, {
  NavigationMode navMode = NavigationMode.traditional,
}) {
  return MediaQuery(
    data: MediaQueryData(size: const Size(1280, 800), navigationMode: navMode),
    child: MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  group('FilmbusterVirtualKeyboard', () {
    testWidgets(
      'types, switches RU/EN/123 layouts, backspaces, clears, and submits',
      (tester) async {
        final controller = TextEditingController();
        String? submitted;
        var voiceTapped = false;

        await tester.pumpWidget(
          _wrap(
            FilmbusterVirtualKeyboard(
              controller: controller,
              initialLanguageCode: 'en',
              onQueryChanged: (_) {},
              onSubmit: (q) => submitted = q,
              onVoicePressed: () => voiceTapped = true,
            ),
          ),
        );

        await tester.tap(find.text('d'));
        await tester.tap(find.text('u'));
        await tester.tap(find.text('n'));
        await tester.tap(find.text('e'));
        await tester.pump();
        expect(controller.text, 'dune');

        // Switch to symbols and append '2'
        await tester.tap(find.text('123'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('2'));
        await tester.pump();
        expect(controller.text, 'dune2');

        // Backspace removes '2'
        await tester.tap(find.byIcon(Icons.backspace_outlined));
        await tester.pump();
        expect(controller.text, 'dune');

        // Switch to Russian layout
        await tester.tap(find.text('RU'));
        await tester.pumpAndSettle();
        expect(find.text('й'), findsOneWidget);

        // Voice button triggers callback
        await tester.tap(find.byIcon(Icons.mic_rounded));
        expect(voiceTapped, isTrue);

        // Submit returns text
        await tester.tap(find.text('Find'));
        expect(submitted, 'dune');

        // Clear empties controller
        await tester.tap(find.text('Clear'));
        expect(controller.text, isEmpty);

        controller.dispose();
      },
    );
  });

  group('VoiceSearchSheet', () {
    testWidgets(
      'renders listening, interim, success, and returns confirmed text',
      (tester) async {
        final engine = _FakeVoiceEngine();
        String? result;

        await tester.pumpWidget(
          _wrap(
            Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  result = await showVoiceSearchSheet(
                    context,
                    engine: engine,
                    initialLocale: VoiceLocale.english,
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open'));
        await tester.pump();
        expect(engine.startedLocales, [VoiceLocale.english]);

        engine.emit(
          const VoiceSearchSnapshot(
            status: VoiceSearchStatus.listening,
            locale: VoiceLocale.english,
            transcript: 'Inter',
            soundLevel: 0.6,
          ),
        );
        await tester.pump();
        expect(find.text('Listening…'), findsOneWidget);

        engine.emit(
          const VoiceSearchSnapshot(
            status: VoiceSearchStatus.success,
            locale: VoiceLocale.english,
            transcript: 'Interstellar',
            isFinal: true,
          ),
        );
        await tester.pump();
        await tester.tap(find.text('Search').last);
        await tester.pumpAndSettle();

        expect(result, 'Interstellar');
        await engine.dispose();
      },
    );

    testWidgets('shows unavailable state gracefully without crashing', (
      tester,
    ) async {
      final engine = _FakeVoiceEngine();

      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => showVoiceSearchSheet(
                context,
                engine: engine,
                initialLocale: VoiceLocale.english,
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pump();
      engine.emit(
        const VoiceSearchSnapshot(
          status: VoiceSearchStatus.unavailable,
          locale: VoiceLocale.english,
        ),
      );
      await tester.pump();
      expect(
        find.text(
          'Voice search is unavailable on this device. Use text search instead.',
        ),
        findsOneWidget,
      );
      await engine.dispose();
    });
  });

  group('SearchCubit layout-correction & remote virtual keyboard', () {
    test(
      'automatically falls back to keyboard-layout corrected query',
      () async {
        final repo = _FakeMovieRepo();
        final cubit = SearchCubit(repo);

        await cubit.search('bynthcntkkfh');
        expect(cubit.state, isA<SearchSuccess>());
        final state = cubit.state as SearchSuccess;
        expect(state.results.single.title, 'Интерстеллар');
        expect(state.correctedQuery, 'интерстеллар');

        await cubit.close();
      },
    );

    testWidgets('opens virtual keyboard on remote Select in directional mode', (
      tester,
    ) async {
      final repo = _FakeMovieRepo();
      final cubit = SearchCubit(repo);

      await tester.pumpWidget(
        _wrap(
          BlocProvider.value(value: cubit, child: const SearchLayout()),
          navMode: NavigationMode.directional,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(FilmbusterVirtualKeyboard), findsNothing);

      // Selecting the focused search field with remote opens the virtual keyboard.
      await tester.sendKeyEvent(LogicalKeyboardKey.select);
      await tester.pumpAndSettle();
      expect(find.byType(FilmbusterVirtualKeyboard), findsOneWidget);

      // Escape dismisses the virtual keyboard back to the search field.
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(FilmbusterVirtualKeyboard), findsNothing);

      await cubit.close();
    });
  });
}
