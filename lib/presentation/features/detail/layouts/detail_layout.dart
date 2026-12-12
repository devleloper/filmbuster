import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/router/back_navigation.dart';
import '../../../../core/router/route_args.dart';
import '../../../../domain/models/movie_source.dart';
import '../../../../domain/models/tmdb_movie_details.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_header.dart';
import '../../../widgets/feedback/status_views.dart';
import '../bloc/detail_cubit.dart';
import '../widgets/detail_content.dart';
import '../widgets/detail_shimmer.dart';
import '../widgets/sources_sheet.dart';

class DetailLayout extends StatelessWidget {
  const DetailLayout({super.key});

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
        source: selected.toPlayerSource(),
        sources: [for (final source in playable) source.toPlayerSource()],
        movieTitle: detail.title,
        artworkPath: detail.backdropPath ?? detail.posterPath,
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
    bool forceChooser = false,
  }) async {
    if (sources case SourcesLoaded(:final first?, :final playable)) {
      MovieSource? chosen = first;
      if (forceChooser || playable.length > 1) {
        chosen = await showSourcesSheet(
          context,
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
      backgroundColor: AppColors.background,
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
                DetailLoading() => const _WithHeader(child: DetailShimmer()),
                DetailFailure(:final message) => _WithHeader(
                  child: ErrorStateView(
                    message: message,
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
                      forceChooser: true,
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

class _WithHeader extends StatelessWidget {
  const _WithHeader({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          AppHeader(onBack: context.popOrGoHome),
          Expanded(child: child),
        ],
      ),
    );
  }
}
