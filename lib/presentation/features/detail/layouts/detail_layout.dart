import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/router/back_navigation.dart';
import '../../../../core/router/route_args.dart';
import '../../../../domain/models/movie_source.dart';
import '../../../../domain/models/tmdb_movie.dart';
import '../../../../domain/models/tmdb_movie_details.dart';
import '../../../../l10n/l10n.dart';
import '../../../widgets/app_header.dart';
import '../../../widgets/feedback/status_views.dart';
import '../bloc/detail_cubit.dart';
import '../widgets/detail_content.dart';
import '../widgets/detail_shimmer.dart';
import '../widgets/sources_sheet.dart';

class DetailLayout extends StatelessWidget {
  const DetailLayout({
    super.key,
    this.isFavorite = false,
    this.onToggleFavorite,
  });

  final bool isFavorite;
  final ValueChanged<TmdbMovie>? onToggleFavorite;

  static Future<void> _launchPlayer(
    BuildContext context, {
    required TmdbMovieDetails detail,
    required MovieSource selected,
    required List<MovieSource> playable,
    Duration? initialPosition,
  }) async {
    await context.push(
      AppRoutes.player,
      extra: PlayerRouteArgs(
        source: selected.toPlayerSource(among: playable),
        sources: [
          for (final source in playable) source.toPlayerSource(among: playable),
        ],
        sourceSizes: {
          for (final source in playable) '${source.url}': ?source.sizeBytes,
        },
        sourceIds: {for (final source in playable) '${source.url}': source.id},
        movieTitle: detail.title,
        movie: detail.toSummary(),
        movieId: detail.id,
        sourceId: selected.id,
        initialPosition: initialPosition,
        isServerStream: selected.kind == SourceKind.stream,
        subtitles: selected.subtitles,
      ),
    );
    if (context.mounted) {
      await context.read<DetailCubit>().refreshSavedPosition();
    }
  }

  static Future<void> _play(
    BuildContext context,
    TmdbMovieDetails detail,
    SourcesStatus sources, {
    Duration? initialPosition,
    bool chooseSource = false,
  }) async {
    if (sources case SourcesLoaded(:final first?, :final playable)) {
      MovieSource? chosen = first;
      if (chooseSource) {
        chosen = await showSourcesSheet(
          context,
          filmTitle: detail.title,
          sources: playable,
          initialSource: first,
        );
      }
      if (chosen == null || !context.mounted) return;
      await _launchPlayer(
        context,
        detail: detail,
        selected: chosen,
        playable: playable,
        initialPosition: initialPosition,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): context.popOrGoHome,
          const SingleActivator(LogicalKeyboardKey.goBack): context.popOrGoHome,
        },
        // Holds focus from the first frame, so the keys work before anything
        // on the page is focused.
        child: FocusScope(
          autofocus: true,
          child: FocusTraversalGroup(
            child: BlocBuilder<DetailCubit, DetailState>(
              builder: (context, state) => switch (state) {
                DetailLoading() => const _Loading(),
                DetailFailure(:final failure) => _WithHeader(
                  child: ErrorStateView(
                    message: context.l10n.failure(failure),
                    onRetry: context.read<DetailCubit>().load,
                    onBack: context.popOrGoHome,
                  ),
                ),
                DetailSuccess(
                  :final detail,
                  :final sources,
                  :final savedPosition,
                  :final watchProviders,
                  :final watchRegion,
                ) =>
                  DetailContent(
                    detail: detail,
                    sources: sources,
                    savedPosition: savedPosition,
                    isFavorite: isFavorite,
                    onToggleFavorite: onToggleFavorite == null
                        ? null
                        : () => onToggleFavorite!(detail.toSummary()),
                    onBack: context.popOrGoHome,
                    onPlay: () => _play(context, detail, sources),
                    onResume: savedPosition == null
                        ? null
                        : () => _play(
                            context,
                            detail,
                            sources,
                            initialPosition: savedPosition,
                          ),
                    onOtherSources: () => _play(
                      context,
                      detail,
                      sources,
                      initialPosition: savedPosition,
                      chooseSource: true,
                    ),
                    onRetrySources: context.read<DetailCubit>().retrySources,
                    watchProviders: watchProviders,
                    watchRegion: watchRegion,
                    onWatchRegionChanged: context
                        .read<DetailCubit>()
                        .changeWatchRegion,
                    onRetryWatchProviders: context
                        .read<DetailCubit>()
                        .retryWatchProviders,
                  ),
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// The placeholder of the page under a working back button.
class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      const Positioned.fill(child: DetailShimmer()),
      AppHeader(onBack: context.popOrGoHome),
    ],
  );
}

class _WithHeader extends StatelessWidget {
  const _WithHeader({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AppHeader(onBack: context.popOrGoHome),
        Expanded(child: child),
      ],
    );
  }
}
