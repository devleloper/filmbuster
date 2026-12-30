import 'package:dio/dio.dart';
import 'package:filmbuster/core/config/app_config.dart';
import 'package:filmbuster/core/config/data_source_mode.dart';
import 'package:filmbuster/core/di/injector.dart';
import 'package:filmbuster/core/mode/app_mode_controller.dart';
import 'package:filmbuster/data/local/app_preferences_impl.dart';
import 'package:filmbuster/data/local/bundled_catalog.dart';
import 'package:filmbuster/data/local/demo_movie_repository.dart';
import 'package:filmbuster/data/local/demo_person_repository.dart';
import 'package:filmbuster/data/remote/tmdb_api_service.dart';
import 'package:filmbuster/data/repositories/cinema_repository_impl.dart';
import 'package:filmbuster/data/repositories/movie_repository_impl.dart';
import 'package:filmbuster/data/repositories/movie_sources_repository_impl.dart';
import 'package:filmbuster/data/repositories/person_repository_impl.dart';
import 'package:filmbuster/domain/models/app_mode.dart';
import 'package:filmbuster/domain/models/server_capabilities.dart';
import 'package:filmbuster/domain/repositories/app_preferences.dart';
import 'package:filmbuster/domain/repositories/cinema_repository.dart';
import 'package:filmbuster/domain/repositories/movie_repository.dart';
import 'package:filmbuster/domain/repositories/movie_sources_repository.dart';
import 'package:filmbuster/domain/repositories/open_movie_repository.dart';
import 'package:filmbuster/domain/repositories/person_repository.dart';
import 'package:filmbuster/presentation/features/player/services/playback_engine.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/disk_assets.dart';
import '../../support/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(resetDependencies);

  test(
    'without a mode or URL the app composes the configured default mode',
    () {
      configureDependencies();
      expect(getIt<DataSourceMode>(), AppConfig.dataSource);
    },
  );

  test('demo wires the bundled catalogue and registers no Dio', () {
    configureDependencies(mode: DataSourceMode.demo);

    expect(getIt<DataSourceMode>(), DataSourceMode.demo);
    expect(getIt<MovieRepository>(), isA<DemoMovieRepository>());
    expect(getIt<PersonRepository>(), isA<DemoPersonRepository>());
    expect(getIt<OpenMovieRepository>(), isA<BundledCatalog>());
    expect(getIt<MovieSourcesRepository>(), same(getIt<OpenMovieRepository>()));
    expect(getIt.isRegistered<Dio>(), isFalse);
    expect(getIt.isRegistered<TmdbApiService>(), isFalse);
  });

  testWidgets('demo films speak the language of the interface, not of the '
      'first preference', (tester) async {
    tester.platformDispatcher.localesTestValue = const [
      Locale('kk'),
      Locale('ru'),
    ];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    configureDependencies(mode: DataSourceMode.demo, bundle: DiskAssetBundle());

    final films = await tester.runAsync(getIt<MovieRepository>().getPopular);

    expect(films!.first.overview, matches(RegExp('[а-я]')));
  });

  test('live wires the API with the given base URL', () {
    configureDependencies(
      mode: DataSourceMode.live,
      baseUrl: 'https://api.example.com',
    );

    expect(getIt<DataSourceMode>(), DataSourceMode.live);
    expect(getIt<Dio>().options.baseUrl, 'https://api.example.com');
    expect(getIt<MovieRepository>(), isA<MovieRepositoryImpl>());
    expect(getIt<PersonRepository>(), isA<PersonRepositoryImpl>());
    expect(getIt<MovieSourcesRepository>(), isA<MovieSourcesRepositoryImpl>());
    expect(getIt<OpenMovieRepository>(), isA<BundledCatalog>());
  });

  test('both modes register a playback engine for the player', () async {
    for (final mode in DataSourceMode.values) {
      configureDependencies(mode: mode, baseUrl: 'https://api.example.com');
      expect(getIt.isRegistered<PlaybackEngine>(), isTrue, reason: '$mode');
      await resetDependencies();
    }
  });

  test('both modes register the app preferences', () async {
    for (final mode in DataSourceMode.values) {
      configureDependencies(mode: mode, baseUrl: 'https://api.example.com');
      expect(getIt.isRegistered<AppPreferences>(), isTrue, reason: '$mode');
      await resetDependencies();
    }
  });

  test('live with an empty base URL is a configuration error', () {
    expect(
      () => configureDependencies(mode: DataSourceMode.live, baseUrl: ''),
      throwsStateError,
    );
  });

  test('switchMode replaces the mode scope and tears down Dio when returning '
      'to demo', () async {
    final prefs = AppPreferencesImpl(InMemorySharedPreferences());
    configureDependencies(mode: DataSourceMode.demo, preferences: prefs);

    expect(getIt.isRegistered<Dio>(), isFalse);
    expect(getIt.isRegistered<CinemaRepository>(), isFalse);

    const caps = ServerCapabilities(
      version: '1.3.0',
      providers: ['openmovies'],
      features: ServerFeatures(),
    );

    await getIt<AppModeController>().acceptConsent();
    await switchMode(
      AppMode.cinema,
      serverUrl: Uri.parse('https://media.home.arpa'),
      capabilities: caps,
    );

    expect(getIt<DataSourceMode>(), DataSourceMode.live);
    expect(getIt.isRegistered<Dio>(), isTrue);
    expect(getIt<Dio>().options.baseUrl, 'https://media.home.arpa');
    expect(getIt<CinemaRepository>(), isA<CinemaRepositoryImpl>());
    expect(getIt<MovieRepository>(), isA<MovieRepositoryImpl>());

    await switchMode(AppMode.demo);

    expect(getIt<DataSourceMode>(), DataSourceMode.demo);
    expect(getIt.isRegistered<Dio>(), isFalse);
    expect(getIt.isRegistered<CinemaRepository>(), isFalse);
    expect(getIt<MovieRepository>(), isA<DemoMovieRepository>());
  });
}
