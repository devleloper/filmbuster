import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/utils/responsive.dart';
import '../../theme/app_theme.dart';
import '../artwork/artwork_direction.dart';
import '../media_image.dart';
import '../window/page_fade.dart';

/// A film's wide still: across the whole box on phones, on the right with a
/// fade towards the text on wider windows.
class StillPicture extends StatelessWidget {
  const StillPicture({
    super.key,
    required this.path,
    required this.size,
    required this.textEnd,
    required this.textShare,
  });

  final String? path;
  final Size size;

  /// Right edge of the text on the still.
  final double textEnd;

  /// Share of the width that the text may take before the fade follows it.
  final double textShare;

  static const double _wideStart = 0.11;
  static const double _narrowStart = 0.31;

  @override
  Widget build(BuildContext context) {
    final direction = ArtworkDirection.of(path);
    final start = ResponsiveLayout.of(context).isCompact
        ? 0.0
        : direction.isNarrow
        ? _narrowStart
        : _wideStart;
    final left = (size.width * start).floorToDouble();
    final width = size.width - left;
    final reach = math.max(0.0, textEnd - size.width * textShare) / width;
    final picture = MediaImage.backdrop(
      path: path,
      width: width,
      height: size.height,
      alignment: direction.alignmentIn(Size(width, size.height)),
      placeholder: const SizedBox.expand(),
      fallback: const SizedBox.expand(),
    );
    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Padding(
        padding: EdgeInsets.only(left: left),
        child: start == 0
            ? picture
            : PageFade(
                gradient: direction.isNarrow
                    ? AppGradients.stillSideNarrow(reach: reach)
                    : AppGradients.stillSide(reach: reach),
                child: picture,
              ),
      ),
    );
  }
}
