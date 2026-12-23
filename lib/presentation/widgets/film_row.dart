import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

import '../../core/utils/tmdb_genres.dart';
import '../../domain/models/tmdb_movie.dart';
import '../../l10n/l10n.dart';
import '../theme/app_theme.dart';
import 'app_focusable.dart';
import 'media_image.dart';
import 'meta_line.dart';
import 'no_poster_placeholder.dart';
import 'rating_label.dart';

/// A film in a vertical list: poster, title and facts.
class FilmRow extends StatelessWidget {
  const FilmRow({
    super.key,
    required this.movie,
    required this.onTap,
    this.focusNode,
  });

  static const Size posterSize = Size(88, 132);
  static const BorderRadius _radius = AppRadius.cardLargeAll;

  final TmdbMovie movie;
  final VoidCallback onTap;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final genre = [
      ...movie.genres,
      ...genreIdsToNames(movie.genreIds),
    ].firstOrNull;

    return AppFocusable(
      onPressed: onTap,
      focusNode: focusNode,
      borderRadius: _radius,
      builder: (context, state, child) => DecoratedBox(
        decoration: BoxDecoration(
          color: state.hovered || state.pressed
              ? AppColors.surfaceRaised
              : AppColors.card,
          borderRadius: _radius,
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxs),
          child: child,
        ),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: posterSize.height),
        child: Row(
          spacing: 14,
          children: [
            ClipRRect(
              borderRadius: AppRadius.controlAll,
              child: MediaImage(
                path: movie.posterPath,
                width: posterSize.width,
                height: posterSize.height,
                fallback: NoPosterPlaceholder(
                  width: posterSize.width,
                  height: posterSize.height,
                ),
              ),
            ),
            Expanded(
              child: Container(
                constraints: BoxConstraints(minHeight: posterSize.height),
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.sm,
                  children: [
                    Text(
                      movie.title,
                      style: AppTextStyles.subsection,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Wrap(
                      spacing: AppSpacing.lg,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        MetaLine.of(
                          movie,
                          l10n,
                          style: AppTextStyles.meta.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        if (movie.voteAverage case final rating?)
                          RatingLabel(
                            rating: rating,
                            style: AppTextStyles.meta,
                          ),
                      ],
                    ),
                    if (genre != null)
                      Text(
                        l10n.genre(genre),
                        style: AppTextStyles.meta.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(right: AppSpacing.md),
              child: Icon(
                Icons.chevron_right,
                size: AppSizes.iconMd,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
