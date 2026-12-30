import 'package:filmbuster/core/settings/app_settings_controller.dart';
import 'package:filmbuster/data/local/app_preferences_impl.dart';
import 'package:filmbuster/domain/models/app_mode.dart';
import 'package:filmbuster/domain/models/tmdb_movie.dart';
import 'package:filmbuster/presentation/features/favorites/view/favorites_screen.dart';
import 'package:filmbuster/presentation/features/history/view/history_screen.dart';
import 'package:filmbuster/presentation/features/settings/view/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app.dart';
import '../support/inter.dart';
import '../support/shared_preferences.dart';
import '../support/test_view.dart';

void main() {
  setUpAll(loadInter);

  const sintel = TmdbMovie(
    id: 101,
    title: 'Sintel',
    releaseDate: '2010-09-30',
    runtime: 15,
  );

  test(
    'AppSettingsController persists favorites, history and user preferences',
    () async {
      final prefs = AppPreferencesImpl(InMemorySharedPreferences());
      final controller = AppSettingsController(preferences: prefs);
      await controller.initialize(mode: AppMode.demo);

      expect(controller.toggleFavorite(sintel), isTrue);
      expect(controller.isFavorite(sintel.id), isTrue);

      controller.recordWatchProgress(
        movie: sintel,
        position: const Duration(minutes: 4),
        duration: const Duration(minutes: 15),
      );
      expect(controller.watchHistory, hasLength(1));

      await controller.setLocaleCode('ru');
      await controller.setAutoplayShowcase(false);
      await controller.setReduceMotion(true);

      // Fresh controller reloads persisted state cleanly.
      final restored = AppSettingsController(preferences: prefs);
      await restored.initialize(mode: AppMode.demo);
      expect(restored.isFavorite(sintel.id), isTrue);
      expect(restored.watchHistory.single.movie.title, 'Sintel');
      expect(restored.localeCode, 'ru');
      expect(restored.autoplayShowcase, isFalse);
      expect(restored.reduceMotion, isTrue);

      // Switching to Cinema isolates mode lists.
      await restored.setMode(AppMode.cinema);
      expect(restored.favorites, isEmpty);
      expect(restored.watchHistory, isEmpty);
    },
  );

  testWidgets('FavoritesScreen renders empty state and saved movies', (
    tester,
  ) async {
    useViewSize(tester, const Size(390, 844));
    final prefs = AppPreferencesImpl(InMemorySharedPreferences());
    final controller = AppSettingsController(preferences: prefs);
    await controller.initialize(mode: AppMode.demo);

    await tester.pumpWidget(
      inApp(FavoritesScreen(settingsController: controller)),
    );
    expect(find.text('No favorites yet'), findsOneWidget);

    controller.toggleFavorite(sintel);
    await tester.pump();
    expect(find.text('Sintel'), findsWidgets);
  });

  testWidgets('HistoryScreen lists watched films and supports clear', (
    tester,
  ) async {
    useViewSize(tester, const Size(390, 844));
    final prefs = AppPreferencesImpl(InMemorySharedPreferences());
    final controller = AppSettingsController(preferences: prefs);
    await controller.initialize(mode: AppMode.demo);
    controller.recordWatchProgress(
      movie: sintel,
      position: const Duration(minutes: 3),
      duration: const Duration(minutes: 15),
    );

    await tester.pumpWidget(
      inApp(HistoryScreen(settingsController: controller)),
    );
    expect(find.text('Sintel'), findsWidgets);
    expect(find.text('Clear history'), findsOneWidget);

    await tester.tap(find.text('Clear history'));
    await tester.pump();
    expect(find.text('No watch history'), findsOneWidget);
  });

  testWidgets('SettingsScreen updates language, toggles, and shows About', (
    tester,
  ) async {
    useViewSize(tester, const Size(390, 844));
    final prefs = AppPreferencesImpl(InMemorySharedPreferences());
    final controller = AppSettingsController(preferences: prefs);
    await controller.initialize(mode: AppMode.demo);

    await tester.pumpWidget(
      inApp(SettingsScreen(settingsController: controller)),
    );
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Playback'), findsOneWidget);

    await tester.tap(find.text('Русский'));
    await tester.pump();
    expect(controller.localeCode, 'ru');

    await tester.tap(find.text('Autoplay featured showcase'));
    await tester.pump();
    expect(controller.autoplayShowcase, isFalse);

    await tester.scrollUntilVisible(find.text('About'), 200);
    expect(find.text('About'), findsOneWidget);
  });
}
