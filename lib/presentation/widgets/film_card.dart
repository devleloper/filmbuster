import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

import '../../core/utils/responsive.dart';
import '../../core/utils/tmdb_genres.dart';
import '../../domain/models/tmdb_movie.dart';
import '../../l10n/l10n.dart';
import '../theme/app_theme.dart';
import 'app_focusable.dart';
import 'artwork/artwork_direction.dart';
import 'film_title.dart';
import 'glass_surface.dart';
import 'media_image.dart';
import 'meta_line.dart';
import 'no_poster_placeholder.dart';
import 'rating_label.dart';

/// A film presented with its still: over the text on phones, beside it on
/// wider windows.
class FilmCard extends StatelessWidget {
  const FilmCard({
    super.key,
    required this.movie,
    required this.onTap,
    this.focusNode,
  });

  static const double maxWidth = 1160;

  final TmdbMovie movie;
  final VoidCallback onTap;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final compact = ResponsiveLayout.of(context).isCompact;
    final radius = compact ? AppRadius.panelAll : AppRadius.panelLargeAll;
    return AppFocusable(
      onPressed: onTap,
      focusNode: focusNode,
      borderRadius: radius,
      builder: (context, state, child) => Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: AppColors.card, borderRadius: radius),
        foregroundDecoration: BoxDecoration(
          color: state.hovered || state.pressed
              ? AppColors.selectedFill
              : AppColors.transparent,
          borderRadius: radius,
          border: Border.all(color: AppColors.glassBorder),
        ),
        child: child,
      ),
      child: compact ? _TallCard(movie: movie) : _WideCard(movie: movie),
    );
  }
}

class _TallCard extends StatelessWidget {
  const _TallCard({required this.movie});

  final TmdbMovie movie;

  static const double _minHeight = 356;
  static const double _stillHeight = 215;
  static const double _chevronTop = 149;
  static const double _chevronSpace = 52;

  @override
  Widget build(BuildContext context) {
    final about = movie.tagline ?? movie.overview;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: _minHeight),
      child: Stack(
        children: [
          Positioned(
            left: 0,
            top: 0,
            right: 0,
            height: _stillHeight,
            child: _Still(movie: movie, shades: [AppGradients.cardDepth]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 122, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.xl,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 15,
                  children: [
                    _Poster(path: movie.posterPath, size: const Size(66, 99)),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(
                          top: 9,
                          right: _chevronSpace,
                        ),
                        child: _Facts(movie: movie, showGenre: true),
                      ),
                    ),
                  ],
                ),
                if (about != null)
                  Text(
                    about,
                    style: AppTextStyles.cardText,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          const Positioned(top: _chevronTop, right: 14, child: _Chevron()),
        ],
      ),
    );
  }
}

class _WideCard extends StatelessWidget {
  const _WideCard({required this.movie});

  final TmdbMovie movie;

  static const double _minHeight = 342;
  static const double _stillStart = 0.24;
  static const double _maxTextWidth = 358;
  static const double _chevronSpace = 44;

  @override
  Widget build(BuildContext context) {
    final overview = movie.overview;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: _minHeight),
      child: Stack(
        children: [
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, constraints) => Padding(
                padding: EdgeInsets.only(
                  left: constraints.maxWidth * _stillStart,
                ),
                child: _Still(movie: movie, shades: const []),
              ),
            ),
          ),
          for (final shade in [
            AppGradients.cardDepthWide,
            AppGradients.cardVignette,
          ])
            Positioned.fill(
              child: DecoratedBox(decoration: BoxDecoration(gradient: shade)),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(36, 66, 36, 40),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.xxl + AppSpacing.xxs,
              children: [
                _Poster(path: movie.posterPath, size: const Size(134, 201)),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(
                      top: AppSpacing.xs,
                      right: _chevronSpace,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 22,
                      children: [
                        _Facts(movie: movie, showGenre: overview == null),
                        if (overview != null)
                          ConstrainedBox(
                            constraints: const BoxConstraints(
                              maxWidth: _maxTextWidth,
                            ),
                            child: Text(
                              overview,
                              style: AppTextStyles.cardTextLarge,
                              maxLines: 5,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Positioned(
            top: 0,
            right: 14,
            bottom: 0,
            child: Center(child: _Chevron()),
          ),
        ],
      ),
    );
  }
}

/// Title, year, length, rating and, where asked for, the genre.
class _Facts extends StatelessWidget {
  const _Facts({required this.movie, required this.showGenre});

  final TmdbMovie movie;
  final bool showGenre;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final compact = ResponsiveLayout.of(context).isCompact;
    final style = compact ? AppTextStyles.factsSmall : AppTextStyles.facts;
    final genre = showGenre
        ? [...movie.genres, ...genreIdsToNames(movie.genreIds)].firstOrNull
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FilmTitle(
          movie.title,
          size: compact ? 30 : 46,
          minSize: compact ? 20 : 30,
          tracking: compact ? -0.047 : -0.03,
        ),
        SizedBox(height: compact ? AppSpacing.xs : AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.lg,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            MetaLine.of(movie, l10n, style: style),
            if (movie.voteAverage case final rating?)
              RatingLabel(rating: rating, style: style),
          ],
        ),
        if (genre != null) ...[
          AppSpacing.vGapXs,
          Text(
            l10n.genre(genre),
            style: AppTextStyles.posterFacts.copyWith(
              color: AppColors.textCaption,
            ),
          ),
        ],
      ],
    );
  }
}

class _Still extends StatelessWidget {
  const _Still({required this.movie, required this.shades});

  final TmdbMovie movie;
  final List<Gradient> shades;

  @override
  Widget build(BuildContext context) {
    final path = movie.backdropPath ?? movie.posterPath;
    return LayoutBuilder(
      builder: (context, constraints) => Stack(
        fit: StackFit.expand,
        children: [
          MediaImage.backdrop(
            path: path,
            width: constraints.maxWidth,
            height: constraints.maxHeight,
            alignment: ArtworkDirection.of(
              path,
            ).alignmentIn(constraints.biggest),
          ),
          for (final shade in shades)
            DecoratedBox(decoration: BoxDecoration(gradient: shade)),
        ],
      ),
    );
  }
}

class _Poster extends StatelessWidget {
  const _Poster({required this.path, required this.size});

  final String? path;
  final Size size;

  static const BorderRadius _radius = AppRadius.smAll;

  @override
  Widget build(BuildContext context) {
    final Size(:width, :height) = size;
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: _radius,
        border: Border.all(color: AppColors.posterBorder),
      ),
      child: ClipRRect(
        borderRadius: _radius,
        child: MediaImage(
          path: path,
          width: width,
          height: height,
          fallback: NoPosterPlaceholder(width: width, height: height),
        ),
      ),
    );
  }
}

class _Chevron extends StatelessWidget {
  const _Chevron();

  @override
  Widget build(BuildContext context) => const GlassSurface(
    tint: GlassTint.clear,
    borderRadius: AppRadius.pillAll,
    child: SizedBox.square(
      dimension: 48,
      child: Icon(Icons.chevron_right, size: 30, color: AppColors.textPrimary),
    ),
  );
}
