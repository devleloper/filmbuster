import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/utils/external_url.dart';
import '../../../../core/utils/media_support.dart';
import '../../../../domain/models/movie_source.dart';
import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_buttons.dart';
import '../../../widgets/glass_sheet.dart';
import '../../../widgets/selectable_row.dart';
import '../../../widgets/text_link.dart';

/// Presents the "Choose a source" modal when a title has multiple playable
/// sources, returning the chosen [MovieSource] when the viewer activates Play.
Future<MovieSource?> showSourcesSheet(
  BuildContext context, {
  required List<MovieSource> sources,
  MovieSource? initialSource,
}) {
  return showGlassModal<MovieSource>(
    context: context,
    builder: (modalContext) => _SourcesSheetBody(
      sources: sources,
      initialSource: initialSource ?? sources.first,
      onPlay: (selected) => Navigator.of(modalContext).pop(selected),
    ),
  );
}

class _SourcesSheetBody extends StatefulWidget {
  const _SourcesSheetBody({
    required this.sources,
    required this.initialSource,
    required this.onPlay,
  });

  final List<MovieSource> sources;
  final MovieSource initialSource;
  final ValueChanged<MovieSource> onPlay;

  @override
  State<_SourcesSheetBody> createState() => _SourcesSheetBodyState();
}

class _SourcesSheetBodyState extends State<_SourcesSheetBody> {
  late MovieSource _selected = widget.initialSource;

  bool _needsConversion(MovieSource source) =>
      source.kind == SourceKind.stream &&
      (source.delivery == SourceDelivery.hls ||
          (kIsWeb && !isBrowserPlayable(source.mimeType, source.codecs)));

  String _subtitleFor(AppLocalizations l10n, MovieSource source) {
    final parts = <String>[
      source.quality,
      if (source.sizeBytes case final bytes?) _formatBytes(bytes),
      if (_needsConversion(source)) l10n.detailConvertedForDevice,
    ];
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return GlassSheet(
      title: l10n.detailChooseSourceTitle,
      footer: SizedBox(
        width: double.infinity,
        child: PrimaryButton(
          onPressed: () => widget.onPlay(_selected),
          child: Text(l10n.actionPlay),
        ),
      ),
      child: ListView(
        shrinkWrap: true,
        padding: GlassSheet.listPadding,
        children: [
          for (final source in widget.sources) ...[
            SelectableRow(
              title: source.providerName,
              subtitle: _subtitleFor(l10n, source),
              isSelected: source.id == _selected.id,
              autofocus: source.id == _selected.id,
              onTap: () => setState(() => _selected = source),
            ),
            Padding(
              padding: const EdgeInsets.only(
                left: AppSpacing.xxxl + AppSpacing.sm,
                bottom: AppSpacing.sm,
              ),
              child: Wrap(
                spacing: AppSpacing.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    '${source.license.name} · ${source.attribution}',
                    style: AppTextStyles.caption,
                  ),
                  if (source.sourcePageUrl case final pageUrl?)
                    TextLink(
                      label: pageUrl.host,
                      style: AppTextStyles.caption,
                      onTap: ExternalUrl.onTapFor(pageUrl),
                      semanticHint: ExternalUrl.semanticHint,
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  static String _formatBytes(int bytes) {
    const gb = 1024 * 1024 * 1024;
    const mb = 1024 * 1024;
    if (bytes >= gb) return '${(bytes / gb).toStringAsFixed(1)} GB';
    return '${(bytes / mb).round()} MB';
  }
}
