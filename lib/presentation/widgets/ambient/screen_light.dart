import 'package:flutter/widgets.dart';

import '../../../core/utils/responsive.dart';
import '../../theme/app_theme.dart';
import 'light_spot.dart';

/// Cool light falling on the page from the top left corner. Screens lay it
/// behind their content.
class ScreenLight extends StatelessWidget {
  const ScreenLight({super.key, required this.child});

  final Widget child;

  static const double _opacity = 0.31;
  static const double _blur = 115;
  static const double _top = -120;
  static const double _widthShare = 0.95;
  static const double _leftShare = 0.242;

  @override
  Widget build(BuildContext context) {
    final layout = ResponsiveLayout.of(context);
    final width = layout.size.width * _widthShare;
    return ClipRect(
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          Positioned(
            left: -width * _leftShare,
            top: _top,
            width: width,
            height: layout.pick(compact: 400, medium: 520, expanded: 640),
            child: const RepaintBoundary(
              child: LightSpot(
                color: AppColors.ambientScreen,
                opacity: _opacity,
                blur: _blur,
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}
