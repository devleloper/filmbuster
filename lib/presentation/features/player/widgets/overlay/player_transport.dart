import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

import '../../../../../l10n/l10n.dart';
import '../../../../theme/app_theme.dart';
import '../../../../widgets/app_focusable.dart';
import '../../models/seek_steps.dart';
import 'player_button.dart';

/// Skip back, play or pause, skip forward.
class PlayerTransport extends StatelessWidget {
  const PlayerTransport({
    super.key,
    required this.isPlaying,
    required this.onPlayPause,
    required this.onSeekBy,
    this.playPauseFocusNode,
    this.isOverVideo = false,
  });

  static const double height = 72;

  final bool isPlaying;
  final VoidCallback onPlayPause;

  /// Gets a signed number of seconds.
  final ValueChanged<int> onSeekBy;
  final FocusNode? playPauseFocusNode;

  /// Puts dark discs behind the skip buttons, so they stay legible over a
  /// bright scene.
  final bool isOverVideo;

  Widget _skipButton(PlayerControl control, IconData icon, String label) {
    final seconds = control == PlayerControl.rewind
        ? -skipSeconds
        : skipSeconds;
    final button = PlayerButton(
      control: control,
      icon: icon,
      label: label,
      onPressed: () => onSeekBy(seconds),
    );
    if (!isOverVideo) return button;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.scrimSoft,
        shape: BoxShape.circle,
      ),
      child: button,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SizedBox(
      height: height,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.lg,
        children: [
          _skipButton(
            PlayerControl.rewind,
            Icons.replay_10,
            l10n.playerSkipBack(skipSeconds),
          ),
          PlayerControlOrder(
            PlayerControl.playPause,
            child: _PlayPauseButton(
              isPlaying: isPlaying,
              onPressed: onPlayPause,
              focusNode: playPauseFocusNode,
            ),
          ),
          _skipButton(
            PlayerControl.forward,
            Icons.forward_10,
            l10n.playerSkipForward(skipSeconds),
          ),
        ],
      ),
    );
  }
}

/// The one yellow control of the player.
class _PlayPauseButton extends StatelessWidget {
  const _PlayPauseButton({
    required this.isPlaying,
    required this.onPressed,
    required this.focusNode,
  });

  final bool isPlaying;
  final VoidCallback onPressed;
  final FocusNode? focusNode;

  static const double _size = 64;
  static const double _iconSize = 32;

  static const _glow = [
    BoxShadow(
      color: AppColors.accentGlow,
      blurRadius: 22,
      offset: Offset(0, 5),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppFocusable(
      onPressed: onPressed,
      semanticLabel: isPlaying ? l10n.playerPause : l10n.playerPlay,
      focusNode: focusNode,
      borderRadius: AppRadius.pillAll,
      builder: (context, state, child) => DecoratedBox(
        decoration: BoxDecoration(
          color: state.pressed
              ? AppColors.accentPressed
              : state.hovered
              ? AppColors.accentHover
              : AppColors.accent,
          shape: BoxShape.circle,
          boxShadow: _glow,
        ),
        child: child,
      ),
      child: SizedBox.square(
        dimension: _size,
        child: Icon(
          isPlaying ? Icons.pause : Icons.play_arrow,
          size: _iconSize,
          color: AppColors.onAccent,
        ),
      ),
    );
  }
}
