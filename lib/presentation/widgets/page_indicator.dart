import 'dart:math' as math;

import 'package:flutter/material.dart' show kMinInteractiveDimension;
import 'package:flutter/widgets.dart';

import '../../l10n/l10n.dart';
import '../theme/app_theme.dart';

/// One dot per page of a carousel, the current page drawn as a wider yellow
/// pill, so it does not rely on colour alone.
///
/// The whole strip is one control: a tap jumps to the nearest page, and
/// screen readers step through the pages as with a slider. A long carousel
/// shows a group of dots at a time.
class PageIndicator extends StatelessWidget {
  const PageIndicator({
    super.key,
    required this.count,
    required this.currentIndex,
    required this.onSelected,
  });

  final int count;
  final int currentIndex;
  final ValueChanged<int> onSelected;

  /// As many full-size dots as fit beside the arrows of a small tablet.
  static const int _groupSize = 7;

  static const double _dotSize = AppSpacing.xs;
  static const double _activeWidth = 26;
  static const double _gap = 10;

  /// Space before the first dot.
  static const double leading = AppSpacing.xxxs;
  static const double _trailing = _gap;

  /// Page whose dot is closest to [x] inside the strip.
  @visibleForTesting
  static int pageAt(double x, {required int count, required int current}) {
    var edge = leading - _gap / 2;
    for (var page = 0; page < count; page++) {
      edge += (page == current ? _activeWidth : _dotSize) + _gap;
      if (x < edge) return page;
    }
    return count - 1;
  }

  int get _dots => math.min(count, _groupSize);

  /// Page of the first dot in the group.
  int get _firstPage =>
      math.min(currentIndex - currentIndex % _groupSize, count - _dots);

  void _step(int delta) => onSelected((currentIndex + delta) % count);

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.of(context, AppDurations.artwork);
    return Semantics(
      container: true,
      slider: true,
      label: context.l10n.carouselPosition,
      value: context.l10n.carouselSlide(currentIndex + 1, count),
      increasedValue: context.l10n.carouselSlide(
        (currentIndex + 1) % count + 1,
        count,
      ),
      decreasedValue: context.l10n.carouselSlide(
        (currentIndex - 1) % count + 1,
        count,
      ),
      onIncrease: () => _step(1),
      onDecrease: () => _step(-1),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTapUp: (details) => onSelected(
            _firstPage +
                pageAt(
                  details.localPosition.dx,
                  count: _dots,
                  current: currentIndex - _firstPage,
                ),
          ),
          child: SizedBox(
            height: kMinInteractiveDimension,
            child: Padding(
              padding: const EdgeInsets.only(left: leading, right: _trailing),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: _gap,
                children: [
                  for (var page = _firstPage; page < _firstPage + _dots; page++)
                    AnimatedContainer(
                      duration: duration,
                      curve: AppCurves.enter,
                      width: page == currentIndex ? _activeWidth : _dotSize,
                      height: _dotSize,
                      decoration: BoxDecoration(
                        color: page == currentIndex
                            ? AppColors.accent
                            : AppColors.indicator,
                        borderRadius: AppRadius.pillAll,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
