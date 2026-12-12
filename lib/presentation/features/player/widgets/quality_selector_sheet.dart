import 'package:flutter/material.dart';

import '../../../../domain/models/player_source.dart';
import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/glass_sheet.dart';
import '../../../widgets/selectable_row.dart';

/// Server-side bitrate cap presets offered when transcoding is enabled.
const List<(int?, String)> kServerBitratePresets = [
  (null, 'Auto'),
  (8000000, '1080p (8 Mbps)'),
  (4000000, '720p (4 Mbps)'),
  (1500000, '480p (1.5 Mbps)'),
];

Future<void> showQualitySelector(
  BuildContext context, {
  required List<PlayerSource> sources,
  required PlayerSource? currentSource,
  required ValueChanged<PlayerSource> onSelected,
  bool showBitrateCaps = false,
  int? selectedMaxBitrate,
  ValueChanged<int?>? onMaxBitrateSelected,
}) => showGlassModal<void>(
  context: context,
  builder: (_) => QualitySelectorSheet(
    sources: sources,
    currentSource: currentSource,
    onSourceSelected: onSelected,
    showBitrateCaps: showBitrateCaps,
    selectedMaxBitrate: selectedMaxBitrate,
    onMaxBitrateSelected: onMaxBitrateSelected,
  ),
);

class QualitySelectorSheet extends StatelessWidget {
  const QualitySelectorSheet({
    super.key,
    required this.sources,
    required this.onSourceSelected,
    this.currentSource,
    this.showBitrateCaps = false,
    this.selectedMaxBitrate,
    this.onMaxBitrateSelected,
  });

  final List<PlayerSource> sources;
  final PlayerSource? currentSource;
  final ValueChanged<PlayerSource> onSourceSelected;
  final bool showBitrateCaps;
  final int? selectedMaxBitrate;
  final ValueChanged<int?>? onMaxBitrateSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final bitrateCallback = onMaxBitrateSelected;
    final presets = <(int?, String)>[
      (null, l10n.playerQualityAuto),
      (8000000, l10n.playerQuality1080p),
      (4000000, l10n.playerQuality720p),
      (1500000, l10n.playerQuality480p),
    ];
    return GlassSheet(
      title: l10n.playerQualityTitle,
      child: ListView(
        shrinkWrap: true,
        padding: GlassSheet.listPadding,
        children: [
          if (showBitrateCaps && bitrateCallback != null) ...[
            for (final (bitrate, label) in presets)
              SelectableRow(
                title: label,
                isSelected: bitrate == selectedMaxBitrate,
                autofocus: bitrate == selectedMaxBitrate,
                onTap: () {
                  bitrateCallback(bitrate);
                  Navigator.pop(context);
                },
                trailing: bitrate == selectedMaxBitrate
                    ? const _CurrentBadge()
                    : null,
              ),
          ] else
            for (final source in sources)
              _SourceRow(
                source: source,
                isCurrent: source.url == currentSource?.url,
                onTap: () {
                  onSourceSelected(source);
                  Navigator.pop(context);
                },
              ),
        ],
      ),
    );
  }
}

class _SourceRow extends StatelessWidget {
  const _SourceRow({
    required this.source,
    required this.isCurrent,
    required this.onTap,
  });

  final PlayerSource source;
  final bool isCurrent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SelectableRow(
      title: source.label,
      isSelected: isCurrent,
      autofocus: isCurrent,
      onTap: onTap,
      trailing: isCurrent ? const _CurrentBadge() : null,
    );
  }
}

class _CurrentBadge extends StatelessWidget {
  const _CurrentBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(left: AppSpacing.sm),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: AppColors.primaryYellow.withValues(alpha: 0.2),
        borderRadius: AppRadius.smAll,
      ),
      child: Text(
        'Current',
        style: AppTextStyles.caption.copyWith(color: AppColors.primaryYellow),
      ),
    );
  }
}
