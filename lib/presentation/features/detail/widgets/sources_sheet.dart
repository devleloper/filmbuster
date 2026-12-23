import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

import '../../../../core/utils/media_support.dart';
import '../../../../domain/models/content_license.dart';
import '../../../../domain/models/movie_source.dart';
import '../../../../domain/services/smart_source_selector.dart';
import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_buttons.dart';
import '../../../widgets/attribution/license_credit.dart';
import '../../../widgets/glass_sheet.dart';
import '../../../widgets/selectable_row.dart';

/// Asks which source to watch. Choosing a row only marks it; the result is
/// the marked source once the viewer confirms, null when the sheet is closed.
Future<MovieSource?> showSourcesSheet(
  BuildContext context, {
  required String filmTitle,
  required List<MovieSource> sources,
  MovieSource? initialSource,
}) => showGlassModal<MovieSource>(
  context: context,
  builder: (_) => _SourcesSheet(
    filmTitle: filmTitle,
    sources: sources,
    initialSource: initialSource ?? sources.first,
  ),
);

/// Variants of one release: they share the provider, the licence and the
/// credit, so these are shown once.
typedef _Release = ({
  String providerName,
  ContentLicense license,
  String attribution,
  Uri? sourcePageUrl,
});

class _SourcesSheet extends StatefulWidget {
  const _SourcesSheet({
    required this.filmTitle,
    required this.sources,
    required this.initialSource,
  });

  final String filmTitle;
  final List<MovieSource> sources;
  final MovieSource initialSource;

  @override
  State<_SourcesSheet> createState() => _SourcesSheetState();
}

class _SourcesSheetState extends State<_SourcesSheet> {
  late MovieSource _selected = widget.initialSource;

  Map<_Release, List<MovieSource>> get _releases {
    final releases = <_Release, List<MovieSource>>{};
    for (final source in widget.sources) {
      releases
          .putIfAbsent((
            providerName: source.providerName,
            license: source.license,
            attribution: source.attribution,
            sourcePageUrl: source.sourcePageUrl,
          ), () => [])
          .add(source);
    }
    return releases;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return GlassSheet(
      title: l10n.detailChooseSourceTitle,
      footer: PrimaryButton(
        icon: Icons.play_arrow,
        onPressed: () => Navigator.of(context).pop(_selected),
        child: Text(l10n.actionPlay),
      ),
      child: ListView(
        shrinkWrap: true,
        padding: GlassSheet.listPadding.copyWith(bottom: 0),
        children: [
          for (final MapEntry(key: release, value: variants)
              in _releases.entries) ...[
            Text(
              '${widget.filmTitle}    /    ${release.providerName}',
              style: AppTextStyles.action.copyWith(
                color: AppColors.textCaption,
              ),
            ),
            const SizedBox(height: 17),
            for (final source in variants) ...[
              SelectableRow(
                title: source.quality,
                subtitle: _rowSubtitle(source, l10n),
                trailing: source.sizeBytes == null
                    ? null
                    : Text(
                        l10n.fileSize(source.sizeBytes!),
                        style: AppTextStyles.fileSize,
                      ),
                isSelected: source.id == _selected.id,
                autofocus: source.id == widget.initialSource.id,
                onTap: () => setState(() => _selected = source),
              ),
              AppSpacing.vGapXxxs,
            ],
            const SizedBox(height: 10),
            LicenseCredit(
              license: release.license,
              attribution: release.attribution,
              sourceUrl: release.sourcePageUrl,
            ),
          ],
        ],
      ),
    );
  }

  static String? _rowSubtitle(MovieSource source, AppLocalizations l10n) {
    final summary = SmartSourceSelector.metadataSummary(source);
    final converted = _needsConversion(source)
        ? l10n.detailConvertedForDevice
        : null;
    if (summary != null && converted != null) return '$summary · $converted';
    return summary ?? converted;
  }

  static bool _needsConversion(MovieSource source) =>
      source.kind == SourceKind.stream &&
      (source.delivery == SourceDelivery.hls ||
          (kIsWeb && !isBrowserPlayable(source.mimeType, source.codecs)));
}
