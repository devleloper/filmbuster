import 'package:flutter/widgets.dart';

import '../theme/app_theme.dart';

/// A film's title as large as its line allows.
///
/// A title that does not fit at [size] shrinks on one line; one that would
/// drop below [minSize] wraps at [wrapSize] instead.
class FilmTitle extends StatelessWidget {
  const FilmTitle(
    this.title, {
    super.key,
    required this.size,
    required this.minSize,
    double? wrapSize,
    this.tracking,
    this.textAlign = TextAlign.start,
  }) : wrapSize = wrapSize ?? minSize;

  final String title;
  final double size;
  final double minSize;
  final double wrapSize;
  final TextAlign textAlign;

  /// Letter spacing as a share of the font size.
  final double? tracking;

  static const int _maxLines = 3;

  @override
  Widget build(BuildContext context) {
    final textScaler = MediaQuery.textScalerOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final fitted = _fittedSize(constraints.maxWidth, textScaler);
        final wraps = fitted < minSize;
        return Text(
          title,
          style: _styleOf(wraps ? wrapSize : fitted),
          textAlign: textAlign,
          softWrap: wraps,
          maxLines: wraps ? _maxLines : 1,
          overflow: wraps ? TextOverflow.ellipsis : TextOverflow.visible,
        );
      },
    );
  }

  TextStyle _styleOf(double size) {
    final tracking = this.tracking;
    return tracking == null
        ? AppTextStyles.filmTitle(size)
        : AppTextStyles.filmTitle(size, tracking: tracking);
  }

  double _fittedSize(double width, TextScaler textScaler) {
    final painter = TextPainter(
      text: TextSpan(text: title, style: _styleOf(size)),
      textDirection: TextDirection.ltr,
      textScaler: textScaler,
      maxLines: 1,
    )..layout();
    final natural = painter.width;
    painter.dispose();
    return natural <= width ? size : size * width / natural;
  }
}
