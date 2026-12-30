import 'package:flutter/widgets.dart';

import '../../../../core/utils/responsive.dart';
import '../../../../domain/models/tmdb_movie_details.dart';
import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/media_image.dart';
import '../../../widgets/meta_line.dart';
import '../../../widgets/no_poster_placeholder.dart';
import '../../../widgets/rating_label.dart';
import '../../../widgets/title_artwork.dart';

/// The poster with the title, year, length, rating and genres beside it.
class FilmFacts extends StatelessWidget {
  const FilmFacts({super.key, required this.detail});

  final TmdbMovieDetails detail;

  static Size posterSizeFor(ResponsiveLayout layout) =>
      layout.isCompact ? const Size(94, 141) : const Size(128, 192);

  @override
  Widget build(BuildContext context) {
    final layout = ResponsiveLayout.of(context);
    final compact = layout.isCompact;
    final posterSize = posterSizeFor(layout);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: compact ? 20 : AppSpacing.xxxl,
      children: [
        _Poster(detail: detail),
        Expanded(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: posterSize.height),
            child: Padding(
              padding: EdgeInsets.symmetric(
                vertical: compact ? AppSpacing.xxxs : AppSpacing.xxs,
              ),
              child: _texts(context, compact: compact),
            ),
          ),
        ),
      ],
    );
  }

  Widget _texts(BuildContext context, {required bool compact}) {
    final l10n = context.l10n;
    final style = compact ? AppTextStyles.meta : AppTextStyles.factsSmall;
    final hasYearOrRuntime =
        (detail.releaseDate != null && detail.releaseDate!.isNotEmpty) ||
        (detail.runtime != null && detail.runtime! > 0);
    final hasMetaRow = hasYearOrRuntime || detail.voteAverage != null;
    final hasGenres = detail.genres.isNotEmpty;
    final hasInfo = hasMetaRow || hasGenres;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      mainAxisSize: MainAxisSize.min,
      children: [
        TitleArtworkView(
          title: detail.title,
          artwork: detail.titleLogo,
          compact: compact,
          fallbackSize: compact ? 40 : 72,
          fallbackMinSize: compact ? 24 : 46,
        ),
        if (hasInfo) ...[
          SizedBox(height: compact ? AppSpacing.md : AppSpacing.xl),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (hasMetaRow)
                Wrap(
                  spacing: AppSpacing.lg,
                  runSpacing: AppSpacing.xxs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (hasYearOrRuntime)
                      MetaLine.of(detail.toSummary(), l10n, style: style),
                    if (detail.voteAverage case final rating?)
                      RatingLabel(rating: rating, style: style),
                  ],
                ),
              if (hasMetaRow && hasGenres)
                SizedBox(height: compact ? AppSpacing.xs : AppSpacing.sm),
              if (hasGenres)
                MetaLine(
                  (compact ? detail.genres.take(1) : detail.genres)
                      .map(l10n.genre)
                      .toList(),
                  style: style.copyWith(color: AppColors.textOnStill),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _Poster extends StatelessWidget {
  const _Poster({required this.detail});

  final TmdbMovieDetails detail;

  @override
  Widget build(BuildContext context) {
    final layout = ResponsiveLayout.of(context);
    final Size(:width, :height) = FilmFacts.posterSizeFor(layout);
    final radius = layout.isCompact
        ? AppRadius.cardAll
        : AppRadius.cardLargeAll;
    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: AppShadows.poster,
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: AppColors.borderStrong),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: MediaImage(
          path: detail.posterPath,
          width: width,
          height: height,
          fallback: NoPosterPlaceholder(width: width, height: height),
        ),
      ),
    );
  }
}
