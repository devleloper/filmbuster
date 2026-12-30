import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

import '../../../../../l10n/l10n.dart';
import '../../../../theme/app_theme.dart';
import '../../../../widgets/app_focusable.dart';
import '../../../../widgets/feedback/app_loading_indicator.dart';
import '../player_commands.dart';
import '../player_menu.dart';
import '../quality_menu.dart';
import '../track_menu.dart';
import 'player_button.dart';
import 'player_overlay_data.dart';

/// Quality, subtitles, audio, picture in picture and fullscreen. A command
/// the film or the platform does not offer is left out.
class PlayerPreferences extends StatelessWidget {
  const PlayerPreferences({
    super.key,
    required this.data,
    required this.commands,
    required this.onMenuOpenChanged,
    this.subtitlesKey,
  });

  final PlayerOverlayData data;
  final PlayerCommands commands;

  /// Reports when a menu opens and when it has closed.
  final ValueChanged<bool> onMenuOpenChanged;

  /// Marks the subtitles button.
  final Key? subtitlesKey;

  Future<void> _open(BuildContext context, String title, Widget menu) async {
    onMenuOpenChanged(true);
    await showPlayerMenu(context, title: title, child: menu);
    onMenuOpenChanged(false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tracks = data.tracks;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.sm,
      children: [
        if (data.hasQualityChoice)
          _QualityChip(
            label: data.supportsBitrateCap
                ? bitrateLabel(l10n, data.maxBitrate)
                : data.currentSource?.label ?? l10n.playerQualityTitle,
            isBusy: data.isSwitchingQuality,
            onPressed: () => _open(
              context,
              l10n.playerQualityTitle,
              data.supportsBitrateCap
                  ? BitrateMenu(
                      selected: data.maxBitrate,
                      onSelected: commands.selectMaxBitrate,
                    )
                  : QualityMenu(
                      sources: data.sources,
                      sizes: data.sourceSizes,
                      current: data.currentSource,
                      onSelected: commands.selectQuality,
                    ),
            ),
          ),
        if (tracks.subtitles.isNotEmpty)
          PlayerButton(
            key: subtitlesKey,
            control: PlayerControl.subtitles,
            icon: Icons.subtitles,
            label: l10n.playerSubtitlesTitle,
            onPressed: () => _open(
              context,
              l10n.playerSubtitlesTitle,
              TrackMenu.subtitles(tracks, commands),
            ),
          ),
        if (tracks.audio.length > 1)
          PlayerButton(
            control: PlayerControl.audio,
            icon: Icons.audiotrack,
            label: l10n.playerAudioTitle,
            onPressed: () => _open(
              context,
              l10n.playerAudioTitle,
              TrackMenu.audio(tracks, commands),
            ),
          ),
        if (data.showAmbientBlurToggle)
          PlayerButton(
            control: PlayerControl.ambientBlur,
            icon: data.ambientBlurEnabled ? Icons.blur_on : Icons.blur_off,
            label: data.ambientBlurEnabled
                ? l10n.playerAmbientBlurOn
                : l10n.playerAmbientBlurOff,
            onPressed: commands.toggleAmbientBlur,
          ),
        if (data.supportsAirPlay)
          PlayerButton(
            control: PlayerControl.airPlay,
            icon: Icons.airplay_rounded,
            label: l10n.playerAirPlayLabel,
            onPressed: commands.openAirPlay,
          ),
        if (data.supportsPip)
          PlayerButton(
            control: PlayerControl.pip,
            icon: Icons.picture_in_picture_alt,
            label: l10n.playerPipLabel,
            onPressed: commands.enterPip,
          ),
        PlayerButton(
          control: PlayerControl.fullscreen,
          icon: data.isEnlarged ? Icons.fullscreen_exit : Icons.fullscreen,
          label: data.isEnlarged
              ? l10n.playerExitFullscreenLabel
              : l10n.playerFullscreenLabel,
          onPressed: commands.toggleFullscreen,
        ),
      ],
    );
  }
}

class _QualityChip extends StatelessWidget {
  const _QualityChip({
    required this.label,
    required this.isBusy,
    required this.onPressed,
  });

  final String label;
  final bool isBusy;
  final VoidCallback onPressed;

  static const double _minWidth = 76;
  static const double _visibleHeight = 44;

  @override
  Widget build(BuildContext context) {
    return PlayerControlOrder(
      PlayerControl.quality,
      child: AppFocusable(
        onPressed: onPressed,
        semanticLabel: context.l10n.playerQualityButton(label),
        borderRadius: AppRadius.pillAll,
        builder: (context, state, child) => Container(
          constraints: const BoxConstraints(
            minWidth: _minWidth,
            minHeight: _visibleHeight,
          ),
          // Two transparent strips complete the 48 dp target.
          margin: const EdgeInsets.symmetric(vertical: AppSpacing.xxxs),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: state.hovered || state.pressed
                ? AppColors.borderStrong
                : AppColors.selectedFill,
            borderRadius: AppRadius.pillAll,
          ),
          child: child,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: AppSpacing.xxxs,
          children: [
            Text(label, style: AppTextStyles.label),
            if (isBusy)
              const AppLoadingIndicator.small()
            else
              const Icon(
                Icons.expand_more,
                size: 18,
                color: AppColors.textPrimary,
              ),
          ],
        ),
      ),
    );
  }
}
