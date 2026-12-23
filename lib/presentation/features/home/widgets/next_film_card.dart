import 'package:flutter/widgets.dart';

import '../../../../core/utils/responsive.dart';
import '../../../../domain/models/tmdb_movie.dart';
import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_focusable.dart';
import '../../../widgets/glass_surface.dart';
import '../../../widgets/media_image.dart';

/// The film that comes next in the showcase; a tap shows it.
class NextFilmCard extends StatelessWidget {
  const NextFilmCard({super.key, required this.movie, required this.onTap});

  final TmdbMovie movie;
  final VoidCallback onTap;

  static const double _height = 80;
  static const double _padding = 7;
  static const double _pictureHeight = 64;

  @override
  Widget build(BuildContext context) {
    final layout = ResponsiveLayout.of(context);
    final l10n = context.l10n;
    final pictureWidth = layout.isExpanded ? 100.0 : 68.0;
    return AppFocusable(
      onPressed: onTap,
      semanticLabel: l10n.carouselShowFilm(movie.title),
      borderRadius: AppRadius.cardLargeAll,
      child: GlassSurface(
        borderRadius: AppRadius.cardLargeAll,
        padding: const EdgeInsets.all(_padding),
        child: SizedBox(
          width: layout.isExpanded ? 280 : 210,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: _height - 2 * _padding,
            ),
            child: Row(
              spacing: AppSpacing.md,
              children: [
                ClipRRect(
                  borderRadius: AppRadius.controlAll,
                  child: MediaImage.backdrop(
                    path: movie.backdropPath,
                    width: pictureWidth,
                    height: _pictureHeight,
                  ),
                ),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 7,
                    children: [
                      Text(
                        l10n.homeNext.toUpperCase(),
                        style: AppTextStyles.eyebrowSmall,
                      ),
                      Text(
                        movie.title,
                        style: AppTextStyles.posterTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
