import 'package:flutter/material.dart' show kMinInteractiveDimension;
import 'package:flutter/widgets.dart';

import '../theme/app_theme.dart';
import 'app_focusable.dart';

/// One dot per page of a carousel, the current page drawn as a wider yellow
/// pill, so it does not rely on colour alone.
///
/// Every dot is a button that selects its page. The dots share the width they
/// are given, each between [minTargetSize] and [maxTargetSize] wide, and wrap
/// onto another line when even the smallest targets do not fit.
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

  static const double maxTargetSize = kMinInteractiveDimension;
  static const double minTargetSize = 24;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final targetSize = (constraints.maxWidth / count).clamp(
          minTargetSize,
          maxTargetSize,
        );
        return Wrap(
          alignment: WrapAlignment.center,
          children: [
            for (var index = 0; index < count; index++)
              _Dot(
                label: 'Slide ${index + 1} of $count',
                active: index == currentIndex,
                size: targetSize,
                onPressed: () => onSelected(index),
              ),
          ],
        );
      },
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({
    required this.label,
    required this.active,
    required this.size,
    required this.onPressed,
  });

  final String label;
  final bool active;
  final double size;
  final VoidCallback onPressed;

  static const double _height = AppSpacing.sm;
  static const double _activeWidth = AppSpacing.xxl;

  @override
  Widget build(BuildContext context) {
    return AppFocusable(
      onPressed: onPressed,
      semanticLabel: label,
      selected: active,
      borderRadius: BorderRadius.all(Radius.circular(size / 2)),
      child: SizedBox.square(
        dimension: size,
        child: Center(
          child: AnimatedContainer(
            duration: AppMotion.of(context, AppDurations.medium),
            curve: Curves.easeInOut,
            width: active ? _activeWidth : _height,
            height: _height,
            decoration: BoxDecoration(
              // Both clear 3:1 against the page background.
              color: active ? AppColors.primaryYellow : AppColors.textTertiary,
              borderRadius: const BorderRadius.all(
                Radius.circular(_height / 2),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
