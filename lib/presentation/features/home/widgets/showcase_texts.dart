import 'package:flutter/widgets.dart';

import '../../../../core/utils/responsive.dart';
import '../../../../core/utils/tmdb_genres.dart';
import '../../../../domain/models/tmdb_movie.dart';
import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/film_title.dart';
import '../../../widgets/meta_line.dart';
import 'showcase_metrics.dart';

/// Title, facts and one sentence about a featured film: centred on phones,
/// from the left on wider windows.
///
/// Every film takes the same height, so the buttons below stay in place.
class ShowcaseTexts extends StatelessWidget {
  const ShowcaseTexts({super.key, required this.movie});

  final TmdbMovie movie;

  static const int _descriptionLines = 3;
  static const int _wideDescriptionLines = 2;

  /// Title width in title sizes: room for a dozen letters.
  static const double _titleWidthRatio = 6.67;

  @override
  Widget build(BuildContext context) {
    final layout = ResponsiveLayout.of(context);
    final metrics = ShowcaseMetrics.of(layout);
    final compact = layout.isCompact;
    final factsStyle = compact ? AppTextStyles.factsSmall : AppTextStyles.facts;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: compact
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        compact ? _title(context, metrics) : _wideTitle(context, metrics),
        const SizedBox(height: AppSpacing.xs),
        ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: AppTextStyles.lineHeightOf(context, factsStyle),
          ),
          child: MetaLine(
            _facts(context.l10n),
            style: factsStyle,
            spaces: 5,
            textAlign: compact ? TextAlign.center : TextAlign.start,
          ),
        ),
        if (!metrics.isLow) ...[
          SizedBox(height: compact ? AppSpacing.md : AppSpacing.lg),
          _description(context, layout, movie.tagline ?? movie.overview),
        ],
      ],
    );
  }

  /// The widest the sentence gets beside a still.
  static double wideDescriptionWidth(ResponsiveLayout layout) =>
      _isLarge(layout) ? 502 : 470;

  static bool _isLarge(ResponsiveLayout layout) =>
      layout.isExpanded && layout.size.height >= 800;

  static double _titleHeight(BuildContext context, ShowcaseMetrics metrics) =>
      AppTextStyles.lineHeightOf(
        context,
        AppTextStyles.filmTitle(metrics.titleSize),
      );

  /// May grow upwards: on phones the texts stand on the bottom edge.
  Widget _title(BuildContext context, ShowcaseMetrics metrics) =>
      ConstrainedBox(
        constraints: BoxConstraints(minHeight: _titleHeight(context, metrics)),
        child: Align(
          heightFactor: 1,
          child: FilmTitle(
            movie.title,
            size: metrics.titleSize,
            minSize: 30,
            textAlign: TextAlign.center,
          ),
        ),
      );

  /// Always one full-size line high. A long title takes two lines of half the
  /// size there, and a very long one shrinks further.
  Widget _wideTitle(BuildContext context, ShowcaseMetrics metrics) => SizedBox(
    height: _titleHeight(context, metrics),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.bottomLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth:
              MediaQuery.textScalerOf(context).scale(metrics.titleSize) *
              _titleWidthRatio,
        ),
        child: FilmTitle(
          movie.title,
          size: metrics.titleSize,
          minSize: metrics.titleSize * 0.6,
          wrapSize: metrics.titleSize * 0.5,
        ),
      ),
    ),
  );

  Widget _description(
    BuildContext context,
    ResponsiveLayout layout,
    String? text,
  ) {
    final compact = layout.isCompact;
    final style = compact
        ? AppTextStyles.leadSmall
        : _isLarge(layout)
        ? AppTextStyles.lead
        : AppTextStyles.leadMedium;
    final lines = compact ? _descriptionLines : _wideDescriptionLines;
    return ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: lines * AppTextStyles.lineHeightOf(context, style),
        maxWidth: compact ? double.infinity : wideDescriptionWidth(layout),
      ),
      child: text == null
          ? null
          : Text(
              text,
              style: style,
              textAlign: compact ? TextAlign.center : TextAlign.start,
              maxLines: lines,
              overflow: TextOverflow.ellipsis,
            ),
    );
  }

  List<String> _facts(AppLocalizations l10n) {
    final genre = [
      ...movie.genres,
      ...genreIdsToNames(movie.genreIds),
    ].firstOrNull;
    return [
      if (movie.releaseYear case final year?) '$year',
      if (genre != null) l10n.genre(genre),
      if (movie.runtime case final minutes?) l10n.metaMinutes(minutes),
    ];
  }
}
