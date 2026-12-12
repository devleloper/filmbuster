import 'package:flutter/material.dart';

import '../../../../core/utils/external_url.dart';
import '../../../../domain/models/watch_providers.dart';
import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_text_field.dart';
import '../../../widgets/feedback/shimmer_placeholder.dart';
import '../../../widgets/glass_sheet.dart';
import '../../../widgets/media_image.dart';
import '../../../widgets/selectable_row.dart';
import '../../../widgets/text_link.dart';
import '../bloc/detail_cubit.dart';

/// Displays legal watch-provider logos grouped by offer type, with a region
/// selector and required JustWatch attribution.
class WhereToWatchSection extends StatelessWidget {
  const WhereToWatchSection({
    super.key,
    required this.status,
    required this.region,
    required this.onRegionChanged,
    required this.onRetry,
  });

  final WatchProvidersStatus status;
  final String region;
  final ValueChanged<String> onRegionChanged;
  final VoidCallback onRetry;

  Future<void> _pickRegion(
    BuildContext context,
    List<String> regions,
    String currentRegion,
  ) async {
    final chosen = await showGlassModal<String>(
      context: context,
      builder: (modalContext) => _RegionPickerSheet(
        regions: regions.isEmpty ? [currentRegion] : regions,
        currentRegion: currentRegion,
        onSelected: (selected) => Navigator.of(modalContext).pop(selected),
      ),
    );
    if (chosen != null && chosen != currentRegion) {
      onRegionChanged(chosen);
    }
  }

  @override
  Widget build(BuildContext context) {
    return switch (status) {
      WatchProvidersHidden() => const SizedBox.shrink(),
      WatchProvidersLoading() => _LoadingBlock(region: region),
      WatchProvidersFailed() => _ErrorBlock(onRetry: onRetry),
      WatchProvidersLoaded(:final result) => _LoadedBlock(
        result: result,
        onChangeRegion: () =>
            _pickRegion(context, result.availableRegions, result.region),
      ),
    };
  }
}

class _LoadingBlock extends StatelessWidget {
  const _LoadingBlock({required this.region});

  final String region;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.md,
      children: [
        Text(
          context.l10n.detailWhereToWatchTitle,
          style: AppTextStyles.titleMedium,
        ),
        ShimmerGroup(
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (var i = 0; i < 4; i++)
                const ShimmerBox(
                  width: AppSizes.providerLogo,
                  height: AppSizes.providerLogo,
                  radius: AppRadius.sm,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ErrorBlock extends StatelessWidget {
  const _ErrorBlock({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Wrap(
      spacing: AppSpacing.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(l10n.detailWatchProvidersError, style: AppTextStyles.bodyMedium),
        TextLink(label: l10n.actionRetry, icon: null, onTap: onRetry),
      ],
    );
  }
}

class _LoadedBlock extends StatelessWidget {
  const _LoadedBlock({required this.result, required this.onChangeRegion});

  final WatchProviderResult result;
  final VoidCallback onChangeRegion;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final groups = <(String, List<WatchProviderEntry>)>[
      if (result.stream.isNotEmpty) (l10n.detailProviderStream, result.stream),
      if (result.free.isNotEmpty) (l10n.detailProviderFree, result.free),
      if (result.ads.isNotEmpty) (l10n.detailProviderAds, result.ads),
      if (result.rent.isNotEmpty) (l10n.detailProviderRent, result.rent),
      if (result.buy.isNotEmpty) (l10n.detailProviderBuy, result.buy),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.md,
      children: [
        Wrap(
          spacing: AppSpacing.md,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              l10n.detailWhereToWatchTitle,
              style: AppTextStyles.titleMedium,
            ),
            TextLink(
              label: l10n.detailRegionButton(result.region),
              icon: Icons.chevron_right_rounded,
              onTap: onChangeRegion,
            ),
          ],
        ),
        if (groups.isEmpty)
          Wrap(
            spacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                l10n.detailNotAvailableInRegion(result.region),
                style: AppTextStyles.bodyMedium,
              ),
              TextLink(
                label: l10n.detailChangeRegion,
                icon: Icons.chevron_right_rounded,
                onTap: onChangeRegion,
              ),
            ],
          )
        else ...[
          for (final (heading, entries) in groups)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.xs,
              children: [
                Text(heading, style: AppTextStyles.caption),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final entry in entries) _ProviderLogo(entry: entry),
                  ],
                ),
              ],
            ),
          if (result.link case final link?)
            TextLink(
              label: l10n.detailSeeAllOnTmdb,
              onTap: ExternalUrl.onTapFor(link),
              semanticHint: ExternalUrl.semanticHint,
            ),
        ],
        Text(
          result.attribution.isNotEmpty
              ? result.attribution
              : l10n.detailJustWatchAttribution,
          style: AppTextStyles.caption,
        ),
      ],
    );
  }
}

class _ProviderLogo extends StatelessWidget {
  const _ProviderLogo({required this.entry});

  final WatchProviderEntry entry;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: entry.name,
      image: true,
      child: Tooltip(
        message: entry.name,
        child: ClipRRect(
          borderRadius: AppRadius.smAll,
          child: MediaImage(
            path: entry.logoPath,
            width: AppSizes.providerLogo,
            height: AppSizes.providerLogo,
            fallback: Container(
              width: AppSizes.providerLogo,
              height: AppSizes.providerLogo,
              color: AppColors.glassSurfaceStrong,
              alignment: Alignment.center,
              padding: const EdgeInsets.all(AppSpacing.xxs),
              child: Text(
                entry.name,
                style: AppTextStyles.caption,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RegionPickerSheet extends StatefulWidget {
  const _RegionPickerSheet({
    required this.regions,
    required this.currentRegion,
    required this.onSelected,
  });

  final List<String> regions;
  final String currentRegion;
  final ValueChanged<String> onSelected;

  @override
  State<_RegionPickerSheet> createState() => _RegionPickerSheetState();
}

class _RegionPickerSheetState extends State<_RegionPickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final trimmed = _query.trim().toLowerCase();
    final filtered = [
      for (final code in widget.regions)
        if (trimmed.isEmpty || code.toLowerCase().contains(trimmed)) code,
    ];

    final l10n = context.l10n;
    return GlassSheet(
      title: l10n.detailChooseRegionTitle,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xxxl,
              vertical: AppSpacing.xs,
            ),
            child: AppTextField(
              hintText: l10n.detailFilterRegionsHint,
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: GlassSheet.listPadding,
              children: [
                for (final code in filtered)
                  SelectableRow(
                    title: code,
                    isSelected: code == widget.currentRegion,
                    autofocus: code == widget.currentRegion,
                    onTap: () => widget.onSelected(code),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
