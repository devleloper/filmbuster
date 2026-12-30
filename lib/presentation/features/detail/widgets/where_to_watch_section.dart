import 'package:flutter/material.dart';

import '../../../../core/utils/external_url.dart';
import '../../../../domain/models/watch_providers.dart';
import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_focusable.dart';
import '../../../widgets/app_text_field.dart';
import '../../../widgets/feedback/shimmer_placeholder.dart';
import '../../../widgets/glass_sheet.dart';
import '../../../widgets/media_image.dart';
import '../../../widgets/selectable_row.dart';
import '../../../widgets/text_link.dart';
import '../bloc/detail_cubit.dart';
import 'watch_provider_catalog.dart';

/// Displays legal watch-provider Liquid Glass icons grouped by offer type,
/// with direct official store links and a region selector.
class WhereToWatchSection extends StatelessWidget {
  const WhereToWatchSection({
    super.key,
    required this.status,
    required this.region,
    required this.onRegionChanged,
    required this.onRetry,
    this.movieTitle = '',
  });

  final WatchProvidersStatus status;
  final String region;
  final ValueChanged<String> onRegionChanged;
  final VoidCallback onRetry;
  final String movieTitle;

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
        movieTitle: movieTitle,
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
        Text(context.l10n.detailWhereToWatchTitle, style: AppTextStyles.action),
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
        Text(l10n.detailWatchProvidersError, style: AppTextStyles.note),
        TextLink(label: l10n.actionRetry, icon: null, onTap: onRetry),
      ],
    );
  }
}

class _LoadedBlock extends StatelessWidget {
  const _LoadedBlock({
    required this.result,
    required this.movieTitle,
    required this.onChangeRegion,
  });

  final WatchProviderResult result;
  final String movieTitle;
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
            Text(l10n.detailWhereToWatchTitle, style: AppTextStyles.action),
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
                style: AppTextStyles.note,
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
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.md,
                  children: [
                    for (final entry in entries)
                      _ProviderLogo(entry: entry, movieTitle: movieTitle),
                  ],
                ),
              ],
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
  const _ProviderLogo({required this.entry, required this.movieTitle});

  final WatchProviderEntry entry;
  final String movieTitle;

  static const double _size = 54;
  static const BorderRadius _squircle = AppRadius.controlAll;

  @override
  Widget build(BuildContext context) {
    final asset = WatchProviderCatalog.assetFor(entry.providerId, entry.name);
    final storeUrl = WatchProviderCatalog.resolveStoreUrl(
      providerId: entry.providerId,
      providerName: entry.name,
      movieTitle: movieTitle,
      backendUrl: entry.url,
    );

    final fallbackBox = Container(
      width: _size,
      height: _size,
      color: AppColors.surfaceRaised,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(AppSpacing.xxs),
      child: Text(
        entry.name,
        style: AppTextStyles.caption,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
      ),
    );

    final artwork = asset != null
        ? Image.asset(
            asset,
            width: _size,
            height: _size,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.medium,
            errorBuilder: (_, _, _) => MediaImage(
              path: entry.logoPath,
              width: _size,
              height: _size,
              fallback: fallbackBox,
            ),
          )
        : MediaImage(
            path: entry.logoPath,
            width: _size,
            height: _size,
            fallback: fallbackBox,
          );

    return Tooltip(
      message: entry.name,
      child: AppFocusable(
        semanticLabel: entry.name,
        semanticHint: ExternalUrl.semanticHint,
        borderRadius: _squircle,
        onPressed: ExternalUrl.onTapFor(storeUrl),
        builder: (context, state, child) {
          final active = state.hovered || state.focused || state.pressed;
          return AnimatedScale(
            duration: AppDurations.press,
            scale: state.pressed
                ? 0.94
                : state.hovered || state.focused
                ? 1.06
                : 1.0,
            child: Container(
              width: _size,
              height: _size,
              decoration: BoxDecoration(
                borderRadius: _squircle,
                boxShadow: AppShadows.poster,
                border: Border.all(
                  color: active ? AppColors.accent : AppColors.borderStrong,
                  width: active ? 1.5 : 1,
                ),
              ),
              child: ClipRRect(
                borderRadius: _squircle,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    child!,
                    IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              AppColors.focus.withValues(alpha: 0.22),
                              AppColors.transparent,
                            ],
                            stops: const [0.0, 0.42],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
        child: artwork,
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
