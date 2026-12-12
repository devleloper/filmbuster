import 'package:flutter/material.dart';

import '../../../../core/utils/external_url.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../domain/models/movie_source.dart';
import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_buttons.dart';
import '../../../widgets/attribution/license_credit.dart';
import '../../../widgets/text_link.dart';
import '../bloc/detail_cubit.dart';

/// Play (or Resume / Start over) with its license credit, or "Sources
/// unavailable" with Retry when the sources failed or came back partial and
/// empty.
class PlaySection extends StatelessWidget {
  const PlaySection({
    super.key,
    required this.title,
    required this.sources,
    required this.onPlay,
    required this.onRetry,
    this.savedPosition,
    this.onResume,
    this.onOtherSources,
  });

  final String title;
  final SourcesStatus sources;
  final VoidCallback onPlay;
  final VoidCallback onRetry;
  final Duration? savedPosition;
  final VoidCallback? onResume;
  final VoidCallback? onOtherSources;

  @override
  Widget build(BuildContext context) {
    return switch (sources) {
      SourcesLoaded(:final first?, :final playable) => _Playable(
        title: title,
        source: first,
        hasMultipleSources: playable.length > 1,
        savedPosition: savedPosition,
        onPlay: onPlay,
        onResume: onResume,
        onOtherSources: onOtherSources,
      ),
      SourcesLoaded(canRetry: true) ||
      SourcesFailed() => _Unavailable(onRetry: onRetry),
      SourcesLoaded() || SourcesLoading() => const SizedBox.shrink(),
    };
  }
}

class _Playable extends StatelessWidget {
  const _Playable({
    required this.title,
    required this.source,
    required this.hasMultipleSources,
    required this.savedPosition,
    required this.onPlay,
    required this.onResume,
    required this.onOtherSources,
  });

  final String title;
  final MovieSource source;
  final bool hasMultipleSources;
  final Duration? savedPosition;
  final VoidCallback onPlay;
  final VoidCallback? onResume;
  final VoidCallback? onOtherSources;

  static String _formatPosition(Duration position) {
    final hours = position.inHours;
    final minutes = position.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = position.inSeconds.remainder(60).toString().padLeft(2, '0');
    return hours > 0 ? '$hours:$minutes:$seconds' : '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final r = ResponsiveLayout.of(context);
    final sourceLabel = source.sourcePageUrl?.host ?? source.providerName;
    final resumePos = savedPosition;
    final hasResume = resumePos != null && onResume != null;
    final formattedResume = resumePos == null
        ? null
        : _formatPosition(resumePos);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (hasResume) ...[
              PrimaryButton(
                onPressed: onResume,
                autofocus: true,
                semanticLabel: l10n.detailResumeSemantic(
                  title,
                  formattedResume!,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.play_arrow_rounded,
                      color: AppColors.black,
                      size: r.scaled(AppSizes.iconSm),
                    ),
                    AppSpacing.hGapSm,
                    Text(
                      l10n.detailResumeFrom(formattedResume),
                      style: r
                          .scaleText(AppTextStyles.bodyLarge)
                          .copyWith(color: AppColors.black),
                    ),
                  ],
                ),
              ),
              SecondaryButton(
                onPressed: onPlay,
                semanticLabel: l10n.detailStartOverSemantic(title),
                child: Text(l10n.detailStartOver),
              ),
            ] else
              PrimaryButton(
                onPressed: onPlay,
                semanticLabel: '${l10n.actionPlay} $title',
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.play_arrow_rounded,
                      color: AppColors.black,
                      size: r.scaled(AppSizes.iconSm),
                    ),
                    AppSpacing.hGapSm,
                    Text(
                      l10n.actionPlay,
                      style: r
                          .scaleText(AppTextStyles.bodyLarge)
                          .copyWith(color: AppColors.black),
                    ),
                  ],
                ),
              ),
            if (hasMultipleSources && onOtherSources != null)
              TextLink(
                label: l10n.detailOtherSources,
                icon: Icons.chevron_right_rounded,
                onTap: onOtherSources,
              ),
          ],
        ),
        AppSpacing.vGapSm,
        LicenseCredit(
          licenseName: source.license.name,
          author: source.attribution,
          sourceLabel: sourceLabel,
          onLicenseTap: ExternalUrl.onTapFor(source.license.url),
          onSourceTap: ExternalUrl.onTapFor(source.sourcePageUrl),
          licenseSemanticLabel: 'License: ${source.license.name}',
          sourceSemanticLabel: 'Source: $sourceLabel',
          linkHint: ExternalUrl.semanticHint,
        ),
      ],
    );
  }
}

class _Unavailable extends StatelessWidget {
  const _Unavailable({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final r = ResponsiveLayout.of(context);
    return Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          'Sources unavailable.',
          style: r.scaleText(AppTextStyles.bodyMedium),
        ),
        SecondaryButton(
          onPressed: onRetry,
          semanticLabel: 'Retry loading sources',
          child: Text('Retry', style: r.scaleText(AppTextStyles.labelMedium)),
        ),
      ],
    );
  }
}
