import 'package:flutter/widgets.dart';

import '../../../../domain/models/player_source.dart';
import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/glass_sheet.dart';
import '../../../widgets/selectable_row.dart';

/// The film's own sources, one row per resolution.
class QualityMenu extends StatelessWidget {
  const QualityMenu({
    super.key,
    required this.sources,
    required this.current,
    required this.onSelected,
    this.sizes = const {},
  });

  final List<PlayerSource> sources;

  /// File sizes in bytes by the URL of the source, as far as they are known.
  final Map<String, int> sizes;
  final PlayerSource? current;
  final ValueChanged<PlayerSource> onSelected;

  @override
  Widget build(BuildContext context) {
    return GlassSheetOptions(
      children: [
        for (final source in sources)
          SelectableRow(
            title: source.label,
            trailing: switch (sizes[source.url]) {
              final bytes? => Text(
                context.l10n.fileSize(bytes),
                style: AppTextStyles.fileSize,
              ),
              null => null,
            },
            isSelected: source.url == current?.url,
            autofocus: source.url == current?.url,
            onTap: () {
              Navigator.pop(context);
              onSelected(source);
            },
          ),
      ],
    );
  }
}

/// Bitrate caps a transcoding server accepts, in bits per second; null lets
/// the server decide.
const List<int?> bitrateCaps = [null, 8000000, 4000000, 1500000];

String bitrateLabel(AppLocalizations l10n, int? bitrate) => switch (bitrate) {
  8000000 => l10n.playerQuality1080p,
  4000000 => l10n.playerQuality720p,
  1500000 => l10n.playerQuality480p,
  _ => l10n.playerQualityAuto,
};

class BitrateMenu extends StatelessWidget {
  const BitrateMenu({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final int? selected;
  final ValueChanged<int?> onSelected;

  @override
  Widget build(BuildContext context) {
    return GlassSheetOptions(
      children: [
        for (final bitrate in bitrateCaps)
          SelectableRow(
            title: bitrateLabel(context.l10n, bitrate),
            isSelected: bitrate == selected,
            autofocus: bitrate == selected,
            onTap: () {
              Navigator.pop(context);
              onSelected(bitrate);
            },
          ),
      ],
    );
  }
}
