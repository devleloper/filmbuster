import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/mode/app_mode_controller.dart';
import '../../../../core/settings/app_settings_controller.dart';
import '../../../../core/utils/media_support.dart';
import '../../../../domain/models/app_mode.dart';
import '../../../../domain/models/movie_source.dart';
import '../../../../domain/repositories/app_preferences.dart';
import '../../../../domain/repositories/cinema_repository.dart';
import '../bloc/detail_cubit.dart';
import '../layouts/detail_layout.dart';

class DetailScreen extends StatelessWidget {
  const DetailScreen({super.key, required this.id});

  final int id;

  static bool _browserPlayable(MovieSource source) => isBrowserPlayable(
    source.mimeType,
    source.codecs,
    isServerStream: source.kind == SourceKind.stream,
  );

  @override
  Widget build(BuildContext context) {
    final modeController = getIt.isRegistered<AppModeController>()
        ? getIt<AppModeController>()
        : null;
    final cinemaRepository = getIt.isRegistered<CinemaRepository>()
        ? getIt<CinemaRepository>()
        : null;
    final preferences = getIt.isRegistered<AppPreferences>()
        ? getIt<AppPreferences>()
        : null;
    final settingsController = getIt.isRegistered<AppSettingsController>()
        ? getIt<AppSettingsController>()
        : null;

    final langCode =
        settingsController?.locale?.languageCode ??
        Localizations.maybeLocaleOf(context)?.languageCode;
    final initialRegion = langCode == 'ru' ? 'RU' : 'US';

    return BlocProvider(
      create: (_) => DetailCubit(
        getIt(),
        getIt(),
        id,
        isPlayable: kIsWeb ? _browserPlayable : null,
        cinemaRepository: cinemaRepository,
        preferences: preferences,
        mode: modeController?.mode ?? AppMode.demo,
        initialRegion: initialRegion,
      )..load(),
      child: settingsController == null
          ? const DetailLayout()
          : ListenableBuilder(
              listenable: settingsController,
              builder: (context, _) => DetailLayout(
                isFavorite: settingsController.isFavorite(id),
                onToggleFavorite: settingsController.toggleFavorite,
              ),
            ),
    );
  }
}
