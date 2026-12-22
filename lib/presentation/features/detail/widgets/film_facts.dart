import 'package:flutter/widgets.dart';

import '../../../../core/utils/responsive.dart';
import '../../../../domain/models/tmdb_movie_details.dart';
import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/film_title.dart';
import '../../../widgets/media_image.dart';
import '../../../widgets/meta_line.dart';
import '../../../widgets/no_poster_placeholder.dart';
import '../../../widgets/rating_label.dart';
import '../../../widgets/still/studio_line.dart';

/// The poster with the title, year, length, rating and genres beside it.
class FilmFacts extends StatelessWidget {
  const FilmFacts({super.key, required this.detail});

  final TmdbMovieDetails detail;

  static Size posterSizeFor(ResponsiveLayout layout) =>
      layout.isCompact ? const Size(78, 117) : const Size(128, 192);

  @override
  Widget build(BuildContext context) {
    final compact = ResponsiveLayout.of(context).isCompact;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: compact ? 18 : AppSpacing.xxxl,
      children: [
        _Poster(detail: detail),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              top: compact ? AppSpacing.xxxs : AppSpacing.sm,
            ),
            child: _texts(context, compact: compact),
          ),
        ),
      ],
    );
  }

  Widget _texts(BuildContext context, {required bool compact}) {
    final l10n = context.l10n;
    final studio = detail.studio;
    final style = compact ? AppTextStyles.meta : AppTextStyles.factsSmall;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (studio != null && !compact)
          Padding(
            padding: const EdgeInsets.only(bottom: 11),
            child: StudioLine(studio: studio, showLeader: false),
          ),
        Semantics(
          header: true,
          child: FilmTitle(
            detail.title,
            size: compact ? 42 : 76,
            minSize: compact ? 26 : 48,
          ),
        ),
        SizedBox(height: compact ? 9 : 14),
        Wrap(
          spacing: AppSpacing.lg,
          runSpacing: AppSpacing.xxs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            MetaLine.of(detail.toSummary(), l10n, style: style),
            if (detail.voteAverage case final rating?)
              RatingLabel(rating: rating, style: style),
          ],
        ),
        SizedBox(height: compact ? AppSpacing.xxs : AppSpacing.xs),
        MetaLine(
          (compact ? detail.genres.take(1) : detail.genres)
              .map(l10n.genre)
              .toList(),
          style: style.copyWith(color: AppColors.textOnStill),
        ),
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
