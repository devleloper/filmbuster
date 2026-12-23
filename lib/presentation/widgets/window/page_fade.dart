import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Fades [child] into the page along [gradient], whose colour is the page's
/// background and whose opacity is how much of the page shows.
///
/// Where the window shows through the page there is no colour to fade to, so
/// the child itself becomes transparent.
class PageFade extends StatelessWidget {
  const PageFade({super.key, required this.gradient, required this.child});

  final Gradient gradient;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (Theme.of(context).isOnGlass) {
      return ShaderMask(
        blendMode: BlendMode.dstOut,
        shaderCallback: gradient.createShader,
        child: child,
      );
    }
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(gradient: gradient),
      child: child,
    );
  }
}
