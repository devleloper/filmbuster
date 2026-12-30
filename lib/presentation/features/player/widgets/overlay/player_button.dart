import 'package:flutter/widgets.dart';

import '../../../../widgets/app_icon_button.dart';

/// The player's controls in keyboard and D-pad traversal order.
enum PlayerControl {
  back,
  enterVr,
  seekBar,
  rewind,
  playPause,
  forward,
  quality,
  subtitles,
  audio,
  ambientBlur,
  airPlay,
  pip,
  fullscreen,
}

class PlayerControlOrder extends StatelessWidget {
  const PlayerControlOrder(this.control, {super.key, required this.child});

  final PlayerControl control;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return FocusTraversalOrder(
      order: NumericFocusOrder(control.index.toDouble()),
      child: child,
    );
  }
}

class PlayerButton extends StatelessWidget {
  const PlayerButton({
    super.key,
    required this.control,
    required this.icon,
    required this.label,
    required this.onPressed,
  }) : _onGlass = false;

  /// On a frosted disc, for a button that floats over the picture.
  const PlayerButton.glass({
    super.key,
    required this.control,
    required this.icon,
    required this.label,
    required this.onPressed,
  }) : _onGlass = true;

  final PlayerControl control;
  final IconData icon;
  final String label;

  final VoidCallback? onPressed;
  final bool _onGlass;

  @override
  Widget build(BuildContext context) {
    return PlayerControlOrder(
      control,
      child: _onGlass
          ? AppIconButton.glass(
              icon: icon,
              semanticLabel: label,
              onPressed: onPressed,
            )
          : AppIconButton(
              icon: icon,
              semanticLabel: label,
              onPressed: onPressed,
            ),
    );
  }
}
