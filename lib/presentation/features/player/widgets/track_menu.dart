import 'package:flutter/widgets.dart';

import '../../../../l10n/l10n.dart';
import '../../../widgets/glass_sheet.dart';
import '../../../widgets/selectable_row.dart';
import '../models/player_tracks.dart';
import 'player_commands.dart';

class TrackMenu extends StatelessWidget {
  const TrackMenu({
    super.key,
    required this.tracks,
    required this.selectedId,
    required this.onSelected,
    this.onOffSelected,
    this.offSelected = false,
  });

  TrackMenu.subtitles(PlayerTracks tracks, PlayerCommands commands, {Key? key})
    : this(
        key: key,
        tracks: tracks.subtitles,
        selectedId: tracks.subtitleId,
        onSelected: commands.selectSubtitleTrack,
        onOffSelected: () => commands.selectSubtitleTrack(null),
        offSelected: tracks.subtitlesOff,
      );

  TrackMenu.audio(PlayerTracks tracks, PlayerCommands commands, {Key? key})
    : this(
        key: key,
        tracks: tracks.audio,
        selectedId: tracks.audioId,
        onSelected: commands.selectAudioTrack,
      );

  final List<MediaTrack> tracks;
  final String? selectedId;

  final ValueChanged<String> onSelected;

  /// Adds an "Off" row when set.
  final VoidCallback? onOffSelected;
  final bool offSelected;

  static String _nameOf(AppLocalizations l10n, int index, MediaTrack track) {
    final title = track.title ?? '';
    return title.isEmpty ? l10n.playerTrackNumber(index + 1) : title;
  }

  void _closeThen(BuildContext context, VoidCallback select) {
    Navigator.pop(context);
    select();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final onOffSelected = this.onOffSelected;
    return GlassSheetOptions(
      children: [
        if (onOffSelected != null)
          SelectableRow(
            title: l10n.playerSubtitlesOff,
            isSelected: offSelected,
            autofocus: offSelected,
            onTap: () => _closeThen(context, onOffSelected),
          ),
        for (final (index, track) in tracks.indexed)
          SelectableRow(
            title: _nameOf(l10n, index, track),
            subtitle: switch (track.language) {
              final language? => l10n.playerTrackLanguage(language),
              null => null,
            },
            isSelected: track.id == selectedId,
            autofocus: track.id == selectedId,
            onTap: () => _closeThen(context, () => onSelected(track.id)),
          ),
      ],
    );
  }
}
