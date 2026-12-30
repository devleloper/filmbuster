import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/utils/external_url.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/utils/tmdb_image_url.dart';
import '../../../../domain/models/tmdb_movie_details.dart';
import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_icon_button.dart';
import '../../../widgets/app_logo.dart';
import '../../../widgets/attribution/license_credit.dart';
import '../../../widgets/movie_poster_reel.dart';
import '../../../widgets/still/film_still.dart';
import '../../../widgets/still/still_picture.dart';
import '../../../widgets/text_link.dart';
import '../bloc/detail_cubit.dart';
import 'crew_section.dart';
import 'film_facts.dart';
import 'film_page_metrics.dart';
import 'play_section.dart';
import 'where_to_watch_section.dart';

/// The film's page: its still fades into the text, and its colour lights the
/// background. The back button stays while the page scrolls.
class DetailContent extends StatelessWidget {
  const DetailContent({
    super.key,
    required this.detail,
    required this.sources,
    required this.onBack,
    required this.onPlay,
    required this.onRetrySources,
    this.savedPosition,
    this.onResume,
    this.onOtherSources,
    this.isFavorite = false,
    this.onToggleFavorite,
    this.watchProviders = const WatchProvidersHidden(),
    this.watchRegion = 'US',
    this.onWatchRegionChanged,
    this.onRetryWatchProviders,
  });

  final TmdbMovieDetails detail;
  final SourcesStatus sources;
  final VoidCallback onBack;
  final VoidCallback onPlay;
  final VoidCallback onRetrySources;
  final Duration? savedPosition;
  final VoidCallback? onResume;
  final VoidCallback? onOtherSources;
  final bool isFavorite;
  final VoidCallback? onToggleFavorite;
  final WatchProvidersStatus watchProviders;
  final String watchRegion;
  final ValueChanged<String>? onWatchRegionChanged;
  final VoidCallback? onRetryWatchProviders;

  @override
  Widget build(BuildContext context) {
    final layout = ResponsiveLayout.of(context);
    final metrics = FilmPageMetrics.of(layout);
    final stillSize = Size(layout.size.width, metrics.stillHeight);
    return Stack(
      children: [
        Positioned.fill(
          child: SingleChildScrollView(
            child: Stack(
              children: [
                FilmStill(
                  size: stillSize,
                  picture: StillPicture(
                    path: detail.backdropPath ?? detail.posterPath,
                    size: stillSize,
                    textEnd: layout.filmMargin + _maxSynopsisWidth,
                    textShare: _textShare,
                  ),
                ),
                if (!layout.isCompact) ...[
                  Positioned(
                    left:
                        layout.filmMargin +
                        AppIconButton.glassSize +
                        AppSpacing.md,
                    top: layout.glassButtonTop,
                    height: AppIconButton.glassSize,
                    child: _BackLabel(onTap: onBack),
                  ),
                  Positioned(
                    top: layout.glassButtonTop + AppSpacing.sm,
                    right: 58,
                    child: const AppLogo(width: 157.56, height: 29.25),
                  ),
                ],
                Padding(
                  padding: EdgeInsets.only(
                    top: metrics.factsTop,
                    bottom:
                        AppSpacing.xxxl + MediaQuery.paddingOf(context).bottom,
                  ),
                  child: _body(context, layout),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          left: layout.filmMargin - (layout.isCompact ? AppSpacing.xxs : 0),
          top: layout.glassButtonTop,
          child: AppIconButton.glass(
            icon: Icons.arrow_back,
            onPressed: onBack,
            semanticLabel: context.l10n.actionBack,
          ),
        ),
        if (onToggleFavorite != null)
          Positioned(
            right: layout.isCompact
                ? layout.trailingMargin - AppSpacing.xxs
                : 58 + 157.56 + AppSpacing.xl,
            top: layout.glassButtonTop,
            child: AppIconButton.glass(
              icon: isFavorite ? Icons.favorite : Icons.favorite_border,
              iconColor: isFavorite ? AppColors.accent : null,
              onPressed: onToggleFavorite,
              semanticLabel: isFavorite
                  ? context.l10n.favoritesRemove
                  : context.l10n.favoritesAdd,
            ),
          ),
      ],
    );
  }

  static const double _maxSynopsisWidth = 620;

  /// Share of a desktop window that the texts on the still take.
  static const double _textShare = 0.507;

  Widget _body(BuildContext context, ResponsiveLayout layout) {
    final l10n = context.l10n;
    final trailer = detail.trailers.firstOrNull;
    final compact = layout.isCompact;
    final credited = switch (sources) {
      SourcesLoaded(:final first?) => first,
      _ => null,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Column(
          children: [
            FilmFacts(detail: detail),
            SizedBox(height: compact ? AppSpacing.xxl : 30),
            PlaySection(
              title: detail.title,
              sources: sources,
              savedPosition: savedPosition,
              onPlay: onPlay,
              onResume: onResume,
              onOtherSources: onOtherSources,
              onRetry: onRetrySources,
            ),
            if (trailer != null)
              TextLink(
                label: l10n.detailWatchTrailer,
                icon: Icons.smart_display_outlined,
                onTap: ExternalUrl.onTapFor(trailer.url),
                semanticLabel: '${l10n.detailWatchTrailer}, ${detail.title}',
                semanticHint: ExternalUrl.semanticHint,
              ),
            SizedBox(height: compact ? AppSpacing.xxl : AppSpacing.xxxl),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxSynopsisWidth),
              child: Text(
                detail.overview ?? l10n.detailNoOverview,
                style: compact
                    ? AppTextStyles.synopsis
                    : AppTextStyles.synopsisLarge,
              ),
            ),
            if (watchProviders is! WatchProvidersHidden) ...[
              AppSpacing.vGapXl,
              WhereToWatchSection(
                status: watchProviders,
                region: watchRegion,
                movieTitle: detail.title,
                onRegionChanged: onWatchRegionChanged ?? (_) {},
                onRetry: onRetryWatchProviders ?? () {},
              ),
            ],
          ],
        ),
        SizedBox(height: compact ? AppSpacing.lg : 18),
        CrewSection(cast: detail.cast, crew: detail.crew),
        if (credited != null)
          _Column(
            children: [
              Padding(
                padding: EdgeInsets.symmetric(
                  vertical: compact ? AppSpacing.lg : 18,
                ),
                child: const SizedBox(
                  height: 1,
                  width: double.infinity,
                  child: ColoredBox(color: AppColors.divider),
                ),
              ),
              LicenseCredit(
                license: credited.license,
                attribution: credited.attribution,
                sourceUrl: credited.sourcePageUrl,
                isModified:
                    TmdbImageUrl.isBundled(detail.posterPath) ||
                    TmdbImageUrl.isBundled(detail.backdropPath),
              ),
            ],
          ),
        if (detail.similar.isNotEmpty) ...[
          AppSpacing.vGapXxl,
          MoviePosterReel(
            title: l10n.detailSimilarTitle,
            leadingMargin: layout.filmMargin,
            movies: detail.similar,
            onMovieTap: (movie) => context.push(AppRoutes.detail(movie.id)),
          ),
        ],
      ],
    );
  }
}

/// Names the back button; it scrolls away with the page, the button stays.
class _BackLabel extends StatelessWidget {
  const _BackLabel({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(context.l10n.actionBack, style: AppTextStyles.label),
      ),
    ),
  );
}

/// Text column between the page margins, no wider than reads well.
class _Column extends StatelessWidget {
  const _Column({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: ResponsiveLayout.of(context).filmMargins,
    child: ConstrainedBox(
      constraints: const BoxConstraints(
        maxWidth: ResponsiveLayout.maxTextWidth,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(width: double.infinity),
          ...children,
        ],
      ),
    ),
  );
}
