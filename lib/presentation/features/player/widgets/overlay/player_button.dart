import 'package:flutter/material.dart' show kMinInteractiveDimension;
import 'package:flutter/widgets.dart';

import '../../../../theme/app_theme.dart';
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
    this.size = kMinInteractiveDimension,
    this.iconSize = AppSizes.iconMd,
  }) : _onGlass = false;

  /// On a frosted disc, for a button that floats over the picture.
  const PlayerButton.glass({
    super.key,
    required this.control,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.iconSize = AppSizes.iconMd,
  }) : size = AppIconButton.glassSize,
       _onGlass = true;

  final PlayerControl control;
  final IconData icon;
  final String label;
  final double size;
  final double iconSize;

  final VoidCallback? onPressed;
  final bool _onGlass;

  @override
  Widget build(BuildContext context) {
    return PlayerControlOrder(
      control,
      child: _onGlass
          ? AppIconButton.glass(
              icon: icon,
              iconSize: iconSize,
              semanticLabel: label,
              onPressed: onPressed,
            )
          : AppIconButton(
              icon: icon,
              size: size,
              iconSize: iconSize,
              semanticLabel: label,
              onPressed: onPressed,
            ),
    );
  }
}
