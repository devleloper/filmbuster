import 'package:flutter/widgets.dart';

import '../../../../core/utils/external_url.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../domain/models/open_movie.dart';
import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/attribution/credit_tile.dart';
import '../../../widgets/media_image.dart';
import '../../../widgets/text_link.dart';

/// The CC BY credit of one open movie: a still, title, year, director, the
/// licensor's attribution verbatim and links to the source and the license.
class OpenMovieCredit extends StatelessWidget {
  const OpenMovieCredit({super.key, required this.movie});

  final OpenMovie movie;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final source = l10n.aboutSourceLink;
    final license = l10n.aboutLicenseLink(movie.license.name);
    return CreditTile(
      picture: _Still(path: movie.stillPath),
      title: '${movie.title}   ·   ${movie.year}',
      details: [l10n.aboutDirectedBy(movie.directedBy), movie.attribution],
      links: [
        TextLink(
          label: source,
          onTap: ExternalUrl.onTapFor(movie.sourceUrl),
          semanticLabel: '$source, ${movie.title}',
          semanticHint: ExternalUrl.semanticHint,
        ),
        TextLink(
          label: license,
          onTap: ExternalUrl.onTapFor(movie.license.url),
          semanticLabel: '$license, ${movie.title}',
          semanticHint: ExternalUrl.semanticHint,
        ),
      ],
    );
  }
}

/// A strip cut from a film's still.
class _Still extends StatelessWidget {
  const _Still({required this.path});

  final String? path;

  static const double _height = 62;
  static const double _wideHeight = 84;

  static final LinearGradient _shade = LinearGradient(
    stops: const [0, 0.6],
    colors: [
      for (final alpha in const [0.5, 0.08])
        AppColors.background.withValues(alpha: alpha),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final height = ResponsiveLayout.of(context).isCompact
        ? _height
        : _wideHeight;
    return ClipRRect(
      borderRadius: AppRadius.smAll,
      child: Container(
        height: height,
        foregroundDecoration: BoxDecoration(
          gradient: _shade,
          borderRadius: AppRadius.smAll,
          border: Border.all(color: AppColors.stillBorder),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) => MediaImage.backdrop(
            path: path,
            width: constraints.maxWidth,
            height: height,
          ),
        ),
      ),
    );
  }
}
