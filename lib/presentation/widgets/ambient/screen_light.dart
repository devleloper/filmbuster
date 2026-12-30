import 'package:flutter/widgets.dart';

import '../../../core/utils/responsive.dart';
import '../../theme/app_theme.dart';
import 'light_spot.dart';

/// Warm light falling on the page from the top left corner. Screens lay it
/// behind their content.
class ScreenLight extends StatelessWidget {
  const ScreenLight({super.key, required this.child});

  final Widget child;

  static const double _opacity = 0.2;
  static const double _blur = 115;
  static const double _top = -120;
  static const double _widthShare = 0.95;
  static const double _leftShare = 0.242;

  @override
  Widget build(BuildContext context) {
    final layout = ResponsiveLayout.of(context);
    final compact = layout.isCompact;
    final width = layout.size.width * (compact ? 1.2 : _widthShare);
    return ClipRect(
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          Positioned(
            left: -width * _leftShare,
            top: compact ? -90 : _top,
            width: width,
            height: layout.pick(compact: 440, medium: 520, expanded: 640),
            child: RepaintBoundary(
              child: LightSpot(
                color: AppColors.ambient,
                opacity: compact ? 0.28 : _opacity,
                blur: compact ? 95 : _blur,
              ),
            ),
          ),
          if (compact)
            Positioned(
              right: -layout.size.width * 0.25,
              top: 190,
              width: layout.size.width * 0.85,
              height: 320,
              child: const RepaintBoundary(
                child: LightSpot(
                  color: AppColors.ambient,
                  opacity: 0.12,
                  blur: 90,
                ),
              ),
            ),
          child,
        ],
      ),
    );
  }
}
