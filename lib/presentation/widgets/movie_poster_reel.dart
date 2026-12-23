import 'package:flutter/widgets.dart';

import '../../core/utils/responsive.dart';
import '../../domain/models/tmdb_movie.dart';
import '../theme/app_theme.dart';
import 'movie_poster_card.dart';

/// A horizontally scrolling row of [MoviePosterCard]s with an optional title.
/// Renders nothing when [movies] is empty.
class MoviePosterReel extends StatelessWidget {
  const MoviePosterReel({
    super.key,
    required this.movies,
    required this.onMovieTap,
    this.title,
    this.leadingMargin,
    this.showFacts = true,
    this.progressOf,
    this.progressLabelOf,
  });

  final List<TmdbMovie> movies;
  final ValueChanged<TmdbMovie> onMovieTap;
  final String? title;

  /// Defaults to the page's left margin.
  final double? leadingMargin;

  /// Whether year and length stand under the title of each film.
  final bool showFacts;

  /// Optional per-movie watch progress (`0.0..1.0`) shown as an inset bar.
  final double? Function(TmdbMovie movie)? progressOf;

  /// Optional per-movie screen-reader label for watch progress.
  final String? Function(TmdbMovie movie)? progressLabelOf;

  @override
  Widget build(BuildContext context) {
    if (movies.isEmpty) return const SizedBox.shrink();

    final layout = ResponsiveLayout.of(context);
    final margins = EdgeInsets.only(
      left: leadingMargin ?? layout.leadingMargin,
      right: layout.trailingMargin,
    );
    final reel = SizedBox(
      height: MoviePosterCard.heightOf(context, showFacts: showFacts),
      child: ListView.separated(
        // The focused card lifts and draws its ring past the row's bounds.
        clipBehavior: Clip.none,
        padding: margins,
        scrollDirection: Axis.horizontal,
        itemCount: movies.length,
        separatorBuilder: (_, _) => SizedBox(width: layout.posterGap),
        itemBuilder: (_, index) {
          final movie = movies[index];
          return MoviePosterCard(
            movie: movie,
            showFacts: showFacts,
            onTap: () => onMovieTap(movie),
            progress: progressOf?.call(movie),
            progressSemanticLabel: progressLabelOf?.call(movie),
          );
        },
      ),
    );

    final title = this.title;
    if (title == null) return reel;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: margins,
          child: _ReelTitle(title: title, count: movies.length),
        ),
        SizedBox(height: layout.pick(compact: 13, medium: 17, expanded: 17)),
        reel,
      ],
    );
  }
}

class _ReelTitle extends StatelessWidget {
  const _ReelTitle({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    final compact = ResponsiveLayout.of(context).isCompact;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      spacing: AppSpacing.md,
      children: [
        Flexible(
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: compact ? AppTextStyles.subsection : AppTextStyles.section,
            ),
          ),
        ),
        ExcludeSemantics(
          child: Text('$count'.padLeft(2, '0'), style: AppTextStyles.count),
        ),
      ],
    );
  }
}
