import 'package:flutter/widgets.dart';

import '../../../core/utils/external_url.dart';
import '../../../domain/models/content_license.dart';
import '../../../l10n/l10n.dart';
import '../../theme/app_theme.dart';
import '../text_link.dart';

/// Credit of an open movie as CC BY asks for it: the licensor's own words,
/// whether the material was changed, and links to the licence and the source.
class LicenseCredit extends StatelessWidget {
  const LicenseCredit({
    super.key,
    required this.license,
    required this.attribution,
    required this.sourceUrl,
    this.isModified = false,
  });

  final ContentLicense license;

  /// Shown word for word.
  final String attribution;
  final Uri? sourceUrl;

  /// The app shows cropped and resized pictures of the film.
  final bool isModified;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sourceUrl = this.sourceUrl;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(attribution, style: AppTextStyles.note),
        if (isModified) ...[
          AppSpacing.vGapXxs,
          Text(l10n.attributionModified, style: AppTextStyles.note),
        ],
        AppSpacing.vGapXxxs,
        Wrap(
          spacing: AppSpacing.xxxl,
          children: [
            TextLink(
              label: license.name,
              onTap: ExternalUrl.onTapFor(license.url),
              semanticLabel: l10n.detailLicenseLink(license.name),
              semanticHint: ExternalUrl.semanticHint,
            ),
            if (sourceUrl != null)
              TextLink(
                label: sourceUrl.host,
                onTap: ExternalUrl.onTapFor(sourceUrl),
                semanticLabel: l10n.detailSourceLink(sourceUrl.host),
                semanticHint: ExternalUrl.semanticHint,
              ),
          ],
        ),
      ],
    );
  }
}
