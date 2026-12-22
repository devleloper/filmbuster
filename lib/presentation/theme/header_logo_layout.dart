import 'dart:ui';

import '../../core/utils/responsive.dart';

/// Size and place of the header logo. The splash animation ends where the
/// Home header draws the logo, so both read these values.
class HeaderLogoLayout {
  const HeaderLogoLayout._(this.size, this.top);

  static const Size splashSize = Size(200, 37);

  factory HeaderLogoLayout.of(ResponsiveLayout layout) {
    if (!layout.isCompact) return const HeaderLogoLayout._(Size(168, 31.19), 7);
    return layout.size.width < _smallPhoneWidth
        ? const HeaderLogoLayout._(Size(125, 23.2), 10)
        : const HeaderLogoLayout._(Size(142, 26.36), 9);
  }

  /// Narrower phones have no room for the full logo beside the mode switch.
  static const double _smallPhoneWidth = 380;

  final Size size;

  /// Offset below [ResponsiveLayout.headerTop].
  final double top;
}
