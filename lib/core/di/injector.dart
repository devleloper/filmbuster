import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart'
    show WidgetsBinding, basicLocaleListResolution;
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/local/app_preferences_impl.dart';
import '../../data/local/bundled_catalog.dart';
import '../../data/local/demo_movie_repository.dart';
import '../../data/local/demo_person_repository.dart';
import '../../data/remote/cinema_api_service.dart';
import '../../data/remote/movie_sources_api_service.dart';
import '../../data/remote/server_prober.dart';
import '../../data/remote/tmdb_api_service.dart';
import '../../data/repositories/cinema_repository_impl.dart';
import '../../data/repositories/movie_repository_impl.dart';
import '../../data/repositories/movie_sources_repository_impl.dart';
import '../../data/repositories/person_repository_impl.dart';
import '../../domain/models/app_mode.dart';
import '../../domain/models/favorite_entry.dart';
import '../../domain/models/movie_source.dart';
import '../../domain/models/server_capabilities.dart';
import '../../domain/models/tmdb_movie.dart';
import '../../domain/models/tmdb_movie_details.dart';
import '../../domain/models/tmdb_person_details.dart';
import '../../domain/models/watch_history_entry.dart';
import '../../domain/repositories/app_preferences.dart';
import '../../domain/repositories/cinema_repository.dart';
import '../../domain/repositories/movie_repository.dart';
import '../../domain/repositories/movie_sources_repository.dart';
import '../../domain/repositories/open_movie_repository.dart';
import '../../domain/repositories/person_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../presentation/features/player/services/media_kit_playback_engine.dart';
import '../../presentation/features/player/services/playback_engine.dart';
import '../config/app_config.dart';
import '../config/data_source_mode.dart';
import '../error/app_failure.dart';
import '../mode/active_playback_registry.dart';
import '../mode/app_mode_controller.dart';
import '../network/dio_factory.dart';
import '../settings/app_settings_controller.dart';
import '../utils/tmdb_image_url.dart';

typedef ModeDioFactory = Dio Function(String baseUrl);

final GetIt getIt = GetIt.instance;

const String _modeScopeName = 'mode';

/// Configures the base DI scope and pushes the initial mode scope.
///
/// Demo mode registers no [Dio], so it cannot send API requests.
void configureDependencies({
  DataSourceMode? mode,
  AssetBundle? bundle,
  String? baseUrl,
  AppPreferences? preferences,
  ServerProber? prober,
  bool? isWeb,
  CinemaWebMode? cinemaWebMode,
  bool? defaultToCinema,
  bool? isOfficialBuild,
  Set<String>? legacyMigrationHosts,
  Uri? sameOriginUri,
  ModeDioFactory? dioFactory,
}) {
  final resolvedMode = mode ?? AppConfig.dataSource;
  final resolvedUrl = baseUrl ?? AppConfig.baseUrl;
  if (resolvedMode == DataSourceMode.live &&
      (resolvedUrl == null || resolvedUrl.trim().isEmpty)) {
    throw StateError('Live mode needs API_BASE_URL.');
  }

  final catalog = BundledCatalog((bundle ?? rootBundle).loadString);
  final resolvedProber = prober ?? DioServerProber();
  final effectiveIsWeb = isWeb ?? kIsWeb;
  final effectiveCinemaWebMode = cinemaWebMode ?? AppConfig.cinemaWebMode;
  final effectiveSameOrigin =
      sameOriginUri ?? (effectiveIsWeb ? _browserOriginOrNull() : null);

  final initialAppMode = resolvedMode == DataSourceMode.demo
      ? AppMode.demo
      : AppMode.cinema;
  final initialUri = resolvedUrl == null ? null : Uri.tryParse(resolvedUrl);

  final playbackRegistry = ActivePlaybackRegistry();
  getIt
    ..registerSingleton<OpenMovieRepository>(catalog)
    ..registerLazySingleton<AppPreferences>(
      () => preferences ?? AppPreferencesImpl(SharedPreferencesAsync()),
    )
    ..registerSingleton<ServerProber>(resolvedProber)
    ..registerSingleton<ActivePlaybackRegistry>(playbackRegistry)
    ..registerFactory<PlaybackEngine>(MediaKitPlaybackEngine.new);

  final resolvedPreferences = preferences ?? _LazyAppPreferences(getIt.call);
  final modeController = AppModeController(
    preferences: resolvedPreferences,
    prober: resolvedProber,
    applyScope: (targetMode, serverUrl) => _replaceModeScope(
      targetMode,
      serverUrl: serverUrl,
      catalog: catalog,
      playbackRegistry: playbackRegistry,
      dioFactory: dioFactory,
    ),
    initialMode: initialAppMode,
    initialServerAddress: initialUri,
    initialServerConnected:
        initialAppMode == AppMode.cinema && initialUri != null,
    isCinemaBlockedOnWeb: AppConfig.resolveCinemaBlockedOnWeb(
      isWeb: effectiveIsWeb,
      cinemaWebMode: effectiveCinemaWebMode,
    ),
    isSameOriginWeb: AppConfig.resolveSameOriginWeb(
      isWeb: effectiveIsWeb,
      cinemaWebMode: effectiveCinemaWebMode,
    ),
    autoStartSameOriginCinema:
        AppConfig.resolveSameOriginWeb(
          isWeb: effectiveIsWeb,
          cinemaWebMode: effectiveCinemaWebMode,
        ) &&
        AppConfig.autoStartSameOriginCinema,
    defaultToCinema: defaultToCinema ?? AppConfig.defaultToCinema,
    isOfficialBuild: isOfficialBuild ?? AppConfig.isOfficialBuild,
    legacyMigrationHosts:
        legacyMigrationHosts ?? AppConfig.legacyMigrationHosts,
    sameOriginUri: effectiveSameOrigin,
  );

  final settingsController = AppSettingsController(
    preferences: resolvedPreferences,
    initialMode: initialAppMode,
  );
  modeController.addListener(() {
    settingsController.setMode(modeController.mode);
  });

  getIt
    ..registerSingleton<AppModeController>(
      modeController,
      dispose: (c) => c.dispose(),
    )
    ..registerSingleton<AppSettingsController>(
      settingsController,
      dispose: (c) => c.dispose(),
    );

  _pushModeScope(
    initialAppMode,
    serverUrl: initialUri,
    catalog: catalog,
    dioFactory: dioFactory,
  );
}

/// Initializes the base DI scope and restores the persisted mode, consent
/// version, and server address for app startup.
Future<AppModeController> bootstrapDependencies({
  AssetBundle? bundle,
  AppPreferences? preferences,
  ServerProber? prober,
  String? fallbackBaseUrl,
  bool? isWeb,
  CinemaWebMode? cinemaWebMode,
  bool? isOfficialBuild,
  Set<String>? legacyMigrationHosts,
  Uri? sameOriginUri,
}) async {
  configureDependencies(
    mode: DataSourceMode.demo,
    bundle: bundle,
    preferences: preferences,
    prober: prober,
    isWeb: isWeb,
    cinemaWebMode: cinemaWebMode,
    isOfficialBuild: isOfficialBuild,
    legacyMigrationHosts: legacyMigrationHosts,
    sameOriginUri: sameOriginUri,
  );
  final controller = getIt<AppModeController>();
  final fallback = fallbackBaseUrl ?? AppConfig.baseUrl;
  await controller.initialize(
    fallbackServerUrl: fallback == null ? null : Uri.tryParse(fallback),
    legacyHosts: legacyMigrationHosts,
  );
  await getIt<AppSettingsController>().initialize(mode: controller.mode);
  return controller;
}

/// Resolves the shared [AppSettingsController] from the composition root.
AppSettingsController resolveSettingsController() =>
    getIt<AppSettingsController>();

/// Switches the active runtime mode and DI scope through [AppModeController].
Future<void> switchMode(
  AppMode target, {
  Uri? serverUrl,
  ServerCapabilities? capabilities,
}) => getIt<AppModeController>().switchMode(
  target,
  serverUrl: serverUrl,
  capabilities: capabilities,
);

Future<void> _replaceModeScope(
  AppMode targetMode, {
  required Uri? serverUrl,
  required BundledCatalog catalog,
  required ActivePlaybackRegistry playbackRegistry,
  ModeDioFactory? dioFactory,
}) async {
  // Release any active server playback session while the current mode scope's
  // Dio client is still alive, before popScope() force-closes it.
  await playbackRegistry.releaseAll();
  if (getIt.currentScopeName == _modeScopeName) {
    await getIt.popScope();
  }
  _pushModeScope(
    targetMode,
    serverUrl: serverUrl,
    catalog: catalog,
    dioFactory: dioFactory,
  );
}

/// The language that the interface itself gets from the viewer's preferences.
String _languageCode() {
  if (getIt.isRegistered<AppSettingsController>()) {
    final override = getIt<AppSettingsController>().localeCode;
    if (override != null) return override;
  }
  return basicLocaleListResolution(
    WidgetsBinding.instance.platformDispatcher.locales,
    AppLocalizations.supportedLocales,
  ).languageCode;
}

void _pushModeScope(
  AppMode mode, {
  required Uri? serverUrl,
  required BundledCatalog catalog,
  ModeDioFactory? dioFactory,
}) {
  getIt.pushNewScope(
    scopeName: _modeScopeName,
    init: (scope) {
      switch (mode) {
        case AppMode.demo:
          TmdbImageUrl.setProxyBase(null);
          scope
            ..registerSingleton<DataSourceMode>(DataSourceMode.demo)
            ..registerLazySingleton<MovieRepository>(
              () => DemoMovieRepository(catalog, languageCode: _languageCode),
            )
            ..registerLazySingleton<PersonRepository>(
              () => DemoPersonRepository(catalog, languageCode: _languageCode),
            )
            ..registerSingleton<MovieSourcesRepository>(catalog);
        case AppMode.cinema when serverUrl != null:
          TmdbImageUrl.setProxyBase(serverUrl);
          final createDio =
              dioFactory ?? (url) => DioFactory.create(baseUrl: url);
          scope
            ..registerSingleton<DataSourceMode>(DataSourceMode.live)
            ..registerLazySingleton<Dio>(
              () => createDio(serverUrl.toString()),
              dispose: (dio) => dio.close(force: true),
            )
            ..registerLazySingleton<TmdbApiService>(
              () => TmdbApiService(scope(), languageCode: _languageCode),
            )
            ..registerLazySingleton<MovieSourcesApiService>(
              () => MovieSourcesApiService(scope()),
            )
            ..registerLazySingleton<CinemaApiService>(
              () => CinemaApiService(scope()),
            )
            ..registerLazySingleton<MovieRepository>(
              () => MovieRepositoryImpl(scope()),
            )
            ..registerLazySingleton<PersonRepository>(
              () => PersonRepositoryImpl(scope()),
            )
            ..registerLazySingleton<MovieSourcesRepository>(
              () => MovieSourcesRepositoryImpl(scope()),
            )
            ..registerLazySingleton<CinemaRepository>(
              () => CinemaRepositoryImpl(scope(), scope()),
            );
        case AppMode.cinema:
          TmdbImageUrl.setProxyBase(null);
          scope
            ..registerSingleton<DataSourceMode>(DataSourceMode.live)
            ..registerSingleton<MovieRepository>(
              const _UnconnectedMovieRepository(),
            )
            ..registerSingleton<PersonRepository>(
              const _UnconnectedPersonRepository(),
            )
            ..registerSingleton<MovieSourcesRepository>(
              const _UnconnectedMovieSourcesRepository(),
            );
      }
    },
  );
}

Uri? _browserOriginOrNull() {
  final base = Uri.base;
  if (!base.hasScheme || (!base.isScheme('http') && !base.isScheme('https'))) {
    return null;
  }
  if (base.host.isEmpty) return null;
  return Uri(
    scheme: base.scheme,
    host: base.host,
    port: base.hasPort ? base.port : null,
  );
}

Future<void> resetDependencies() {
  TmdbImageUrl.setProxyBase(null);
  return getIt.reset();
}

class _UnconnectedMovieRepository implements MovieRepository {
  const _UnconnectedMovieRepository();

  static const _failure = NetworkFailure(
    message: 'Connect your server to browse Cinema.',
  );

  @override
  Future<List<TmdbMovie>> search(String query) => Future.error(_failure);

  @override
  Future<TmdbMovieDetails> getDetails(int tmdbId) => Future.error(_failure);

  @override
  Future<List<TmdbMovie>> getPopular() => Future.error(_failure);

  @override
  Future<List<TmdbMovie>> getTopRated() => Future.error(_failure);

  @override
  Future<List<TmdbMovie>> getTrending() => Future.error(_failure);
}

class _UnconnectedPersonRepository implements PersonRepository {
  const _UnconnectedPersonRepository();

  static const _failure = NetworkFailure(
    message: 'Connect your server to browse Cinema.',
  );

  @override
  Future<TmdbPersonDetails> getDetails(int personId) => Future.error(_failure);

  @override
  Future<List<TmdbMovie>> getMovies(int personId) => Future.error(_failure);
}

class _UnconnectedMovieSourcesRepository implements MovieSourcesRepository {
  const _UnconnectedMovieSourcesRepository();

  @override
  Future<MovieSourceList> getSources(int tmdbId) =>
      Future.value(const MovieSourceList());
}

/// Defers platform [SharedPreferencesAsync] construction until a preference is
/// actually read or written, so unit and demo widget tests that never touch
/// persistence need not install a platform fake.
class _LazyAppPreferences
    implements
        AppPreferences,
        ModePreferenceMetadata,
        FavoritesPreferences,
        WatchHistoryPreferences,
        UserSettingsPreferences {
  _LazyAppPreferences(this._resolve);

  final AppPreferences Function() _resolve;

  @override
  Future<AppMode> mode() => _resolve().mode();

  @override
  Future<AppMode?> rawStoredMode() => switch (_resolve()) {
    final ModePreferenceMetadata target => target.rawStoredMode(),
    final target => target.mode(),
  };

  @override
  Future<bool> isModeExplicit() => switch (_resolve()) {
    final ModePreferenceMetadata target => target.isModeExplicit(),
    _ => Future.value(false),
  };

  @override
  Future<void> setModeChoice(AppMode mode, {required bool explicit}) =>
      switch (_resolve()) {
        final ModePreferenceMetadata target => target.setModeChoice(
          mode,
          explicit: explicit,
        ),
        final target => target.setMode(mode),
      };

  @override
  Future<int> modeMigrationVersion() => switch (_resolve()) {
    final ModePreferenceMetadata target => target.modeMigrationVersion(),
    _ => Future.value(0),
  };

  @override
  Future<void> setModeMigrationVersion(int version) => switch (_resolve()) {
    final ModePreferenceMetadata target => target.setModeMigrationVersion(
      version,
    ),
    _ => Future.value(),
  };

  @override
  Future<void> setMode(AppMode mode) => _resolve().setMode(mode);

  @override
  Future<String?> acceptedConsentVersion() =>
      _resolve().acceptedConsentVersion();

  @override
  Future<void> setAcceptedConsentVersion(String version) =>
      _resolve().setAcceptedConsentVersion(version);

  @override
  Future<Uri?> serverAddress() => _resolve().serverAddress();

  @override
  Future<void> setServerAddress(Uri address) =>
      _resolve().setServerAddress(address);

  @override
  Future<Duration?> playbackPosition(AppMode mode, int movieId) =>
      _resolve().playbackPosition(mode, movieId);

  @override
  Future<void> setPlaybackPosition(
    AppMode mode,
    int movieId,
    Duration position,
  ) => _resolve().setPlaybackPosition(mode, movieId, position);

  @override
  Future<void> clearPlaybackPosition(AppMode mode, int movieId) =>
      _resolve().clearPlaybackPosition(mode, movieId);

  @override
  Future<List<FavoriteEntry>> favorites(AppMode mode) => switch (_resolve()) {
    final FavoritesPreferences target => target.favorites(mode),
    _ => Future.value(const []),
  };

  @override
  Future<void> saveFavorites(AppMode mode, List<FavoriteEntry> entries) =>
      switch (_resolve()) {
        final FavoritesPreferences target => target.saveFavorites(
          mode,
          entries,
        ),
        _ => Future.value(),
      };

  @override
  Future<List<WatchHistoryEntry>> watchHistory(AppMode mode) =>
      switch (_resolve()) {
        final WatchHistoryPreferences target => target.watchHistory(mode),
        _ => Future.value(const []),
      };

  @override
  Future<void> saveWatchHistory(
    AppMode mode,
    List<WatchHistoryEntry> entries,
  ) => switch (_resolve()) {
    final WatchHistoryPreferences target => target.saveWatchHistory(
      mode,
      entries,
    ),
    _ => Future.value(),
  };

  @override
  Future<String?> localeCode() => switch (_resolve()) {
    final UserSettingsPreferences target => target.localeCode(),
    _ => Future.value(null),
  };

  @override
  Future<void> setLocaleCode(String? code) => switch (_resolve()) {
    final UserSettingsPreferences target => target.setLocaleCode(code),
    _ => Future.value(),
  };

  @override
  Future<bool> autoplayShowcase() => switch (_resolve()) {
    final UserSettingsPreferences target => target.autoplayShowcase(),
    _ => Future.value(true),
  };

  @override
  Future<void> setAutoplayShowcase(bool enabled) => switch (_resolve()) {
    final UserSettingsPreferences target => target.setAutoplayShowcase(enabled),
    _ => Future.value(),
  };

  @override
  Future<bool> reduceMotion() => switch (_resolve()) {
    final UserSettingsPreferences target => target.reduceMotion(),
    _ => Future.value(false),
  };

  @override
  Future<void> setReduceMotion(bool enabled) => switch (_resolve()) {
    final UserSettingsPreferences target => target.setReduceMotion(enabled),
    _ => Future.value(),
  };
}
