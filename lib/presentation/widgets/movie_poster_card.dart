import 'package:flutter/rendering.dart' show RenderAbstractViewport;
import 'package:flutter/widgets.dart';

import '../../core/utils/responsive.dart';
import '../../domain/models/tmdb_movie.dart';
import '../../l10n/l10n.dart';
import '../theme/app_theme.dart';
import 'app_progress_bar.dart';
import 'focusable_lift_card.dart';
import 'media_image.dart';
import 'meta_line.dart';
import 'no_poster_placeholder.dart';

/// A movie's poster with its title and facts below, sized for the current
/// window class.
class MoviePosterCard extends StatelessWidget {
  const MoviePosterCard({
    super.key,
    required this.movie,
    required this.onTap,
    this.showFacts = true,
    this.progress,
    this.progressSemanticLabel,
  });

  final TmdbMovie movie;
  final VoidCallback onTap;

  /// Whether year and length stand under the title.
  final bool showFacts;

  /// Optional watch progress (`0.0..1.0`); rendered as an inset bar at the
  /// bottom of the poster when between 2% and 95%.
  final double? progress;

  /// Optional screen-reader text describing [progress] (for example,
  /// "12 minutes left").
  final String? progressSemanticLabel;

  static const double _captionGap = AppSpacing.md;
  static const double _factsGap = AppSpacing.xxs;
  static const int _titleLines = 2;

  /// Height of a card whose title takes all its lines.
  static double heightOf(BuildContext context, {bool showFacts = true}) {
    final layout = ResponsiveLayout.of(context);
    final title = AppTextStyles.lineHeightOf(context, _titleStyle(layout));
    final facts = AppTextStyles.lineHeightOf(context, _factsStyle(layout));
    return layout.posterCardHeight +
        _captionGap +
        _titleLines * title +
        (showFacts ? _factsGap + facts : 0);
  }

  static TextStyle _titleStyle(ResponsiveLayout layout) => layout.isCompact
      ? AppTextStyles.posterTitleSmall
      : AppTextStyles.posterTitle;

  static TextStyle _factsStyle(ResponsiveLayout layout) => layout.isCompact
      ? AppTextStyles.posterFactsSmall
      : AppTextStyles.posterFacts;

  static const double _minVisibleProgress = 0.02;
  static const double _maxVisibleProgress = 0.95;

  double? get _visibleProgress => switch (progress) {
    final value?
        when value >= _minVisibleProgress && value <= _maxVisibleProgress =>
      value,
    _ => null,
  };

  /// Moving focus scrolls no further than to the poster, which leaves the
  /// title under it below the edge of the page. A poster that is out of sight
  /// stays there: focus came back to it from another screen or window.
  void _revealCaption(BuildContext context, double posterHeight) {
    final page = Scrollable.maybeOf(context, axis: Axis.vertical);
    if (page == null) return;
    final card = context.findRenderObject()! as RenderBox;
    final window = page.context.findRenderObject()! as RenderBox;
    RenderAbstractViewport? viewport;
    for (
      RenderObject? node = card.parent;
      node != null && node != window;
      node = node.parent
    ) {
      if (node is RenderAbstractViewport) viewport = node;
    }
    final top = viewport != null
        ? viewport.getOffsetToReveal(card, 0).offset - page.position.pixels
        : card.localToGlobal(Offset.zero, ancestor: window).dy;
    final isPosterInView = top + posterHeight < window.size.height + 1;
    if (!isPosterInView) return;
    Scrollable.ensureVisible(
      context,
      alignment: 1,
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
    );
  }

  @override
  Widget build(BuildContext context) {
    final layout = ResponsiveLayout.of(context);
    final width = layout.posterCardWidth;
    final height = layout.posterCardHeight;
    final visibleProgress = _visibleProgress;

    final radius = layout.isCompact
        ? AppRadius.cardAll
        : AppRadius.cardLargeAll;

    final poster = FocusableLiftCard(
      onTap: onTap,
      borderRadius: radius,
      semanticLabel: [
        movie.title,
        ?movie.releaseYear?.toString(),
        if (visibleProgress != null) ?progressSemanticLabel,
      ].join(', '),
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: AppShadows.poster,
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: radius,
          border: const Border.fromBorderSide(
            BorderSide(color: AppColors.posterBorder),
          ),
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Stack(
            fit: StackFit.expand,
            children: [
              MediaImage(
                path: movie.posterPath,
                width: width,
                height: height,
                fallback: NoPosterPlaceholder(
                  title: movie.title,
                  width: width,
                  height: height,
                ),
              ),
              if (visibleProgress != null)
                Positioned(
                  left: AppSpacing.sm,
                  right: AppSpacing.sm,
                  bottom: AppSpacing.sm,
                  child: AppProgressBar(value: visibleProgress),
                ),
            ],
          ),
        ),
      ),
    );

    return SizedBox(
      width: width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Focus(
            canRequestFocus: false,
            skipTraversal: true,
            includeSemantics: false,
            onFocusChange: (focused) {
              if (focused) _revealCaption(context, height);
            },
            child: poster,
          ),
          const SizedBox(height: _captionGap),
          // The poster already carries these texts for screen readers.
          GestureDetector(
            onTap: onTap,
            excludeFromSemantics: true,
            child: ExcludeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: _factsGap,
                children: [
                  Text(
                    movie.title,
                    style: _titleStyle(layout),
                    maxLines: _titleLines,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (showFacts)
                    MetaLine.of(
                      movie,
                      context.l10n,
                      style: _factsStyle(layout),
                      spaces: 3,
                      maxLines: 1,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
