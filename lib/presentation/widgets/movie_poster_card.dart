import 'package:flutter/widgets.dart';

import '../../core/utils/responsive.dart';
import '../../domain/models/tmdb_movie.dart';
import '../theme/app_theme.dart';
import 'app_progress_bar.dart';
import 'focusable_lift_card.dart';
import 'media_image.dart';
import 'no_poster_placeholder.dart';
import 'rating_label.dart';

/// A movie's poster above its title, rating and release year, sized for the
/// current breakpoint and text scale.
class MoviePosterCard extends StatelessWidget {
  const MoviePosterCard({
    super.key,
    required this.movie,
    required this.onTap,
    this.progress,
    this.progressSemanticLabel,
  });

  final TmdbMovie movie;
  final VoidCallback onTap;

  /// Optional watch progress (`0.0..1.0`); rendered as an inset bar at the
  /// bottom of the poster when between 2% and 95%.
  final double? progress;

  /// Optional screen-reader text describing [progress] (for example,
  /// "12 minutes left").
  final String? progressSemanticLabel;

  static const int _titleMaxLines = 2;
  static const double _minVisibleProgress = 0.02;
  static const double _maxVisibleProgress = 0.95;

  static const _border = Border.fromBorderSide(
    BorderSide(color: AppColors.border),
  );

  static TextStyle _titleStyle(ResponsiveLayout r) =>
      r.scaleText(AppTextStyles.captionStrong);

  static TextStyle _detailStyle(ResponsiveLayout r) =>
      r.scaleText(AppTextStyles.caption);

  static EdgeInsets _captionPadding(ResponsiveLayout r) => EdgeInsets.symmetric(
    horizontal: r.scaled(AppSpacing.sm),
    vertical: r.scaled(AppSpacing.xxs),
  );

  /// Card height for the current breakpoint and text scale. The caption
  /// always reserves two title lines, so cards in a row line up.
  static double heightFor(BuildContext context) {
    final r = ResponsiveLayout.of(context);
    final caption =
        _captionPadding(r).vertical +
        AppTextStyles.lineHeightOf(context, _titleStyle(r)) * _titleMaxLines +
        r.scaled(AppSpacing.xxxs) +
        AppTextStyles.lineHeightOf(context, _detailStyle(r));
    return (_border.dimensions.vertical + r.posterCardHeight + caption)
        .ceilToDouble();
  }

  bool get _showsProgress {
    final value = progress;
    return value != null &&
        value >= _minVisibleProgress &&
        value <= _maxVisibleProgress;
  }

  @override
  Widget build(BuildContext context) {
    final r = ResponsiveLayout.of(context);
    final radius = Radius.circular(r.scaled(AppRadius.lg));
    final width = r.posterCardWidth;
    final showsProgress = _showsProgress;
    final progressValue = progress;
    final progressLabel = progressSemanticLabel;

    return FocusableLiftCard(
      onTap: onTap,
      borderRadius: BorderRadius.all(radius),
      child: Container(
        width: width,
        height: heightFor(context),
        decoration: BoxDecoration(
          color: AppColors.glassSurfaceStrong,
          borderRadius: BorderRadius.all(radius),
          border: _border,
        ),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.vertical(top: radius),
                  child: SizedBox(
                    width: width,
                    height: r.posterCardHeight,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        MediaImage(
                          path: movie.posterPath,
                          width: width,
                          height: r.posterCardHeight,
                          fallback: NoPosterPlaceholder(
                            width: width,
                            height: r.posterCardHeight,
                          ),
                        ),
                        if (showsProgress && progressValue != null)
                          Positioned(
                            left: AppSpacing.xs,
                            right: AppSpacing.xs,
                            bottom: AppSpacing.xs,
                            child: ExcludeSemantics(
                              child: AppProgressBar(value: progressValue),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: _captionPadding(r),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: r.scaled(AppSpacing.xxxs),
                    children: [
                      Text(
                        movie.title,
                        maxLines: _titleMaxLines,
                        overflow: TextOverflow.ellipsis,
                        style: _titleStyle(r),
                      ),
                      _Details(movie: movie, style: _detailStyle(r)),
                    ],
                  ),
                ),
              ],
            ),
            if (showsProgress && progressLabel != null)
              Positioned.fill(
                child: IgnorePointer(child: Semantics(label: progressLabel)),
              ),
          ],
        ),
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.movie, required this.style});

  final TmdbMovie movie;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final rating = movie.voteAverage;
    final year = movie.releaseYear;

    return Row(
      spacing: AppSpacing.xs,
      children: [
        if (rating != null)
          RatingLabel(
            rating: rating,
            style: style.copyWith(color: AppColors.textPrimary),
          ),
        if (year != null)
          Flexible(
            child: Text('$year', overflow: TextOverflow.ellipsis, style: style),
          ),
      ],
    );
  }
}
