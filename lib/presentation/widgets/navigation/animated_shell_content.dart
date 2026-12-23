import 'package:flutter/widgets.dart';

import '../../theme/app_theme.dart';

/// Keeps every tab branch mounted and fades to the current one. The old one is
/// gone before the new one appears, as both can be see-through.
class AnimatedShellContent extends StatelessWidget {
  const AnimatedShellContent({
    super.key,
    required this.currentIndex,
    required this.children,
  });

  final int currentIndex;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        for (final (index, child) in children.indexed)
          _ShellBranch(visible: index == currentIndex, child: child),
      ],
    );
  }
}

class _ShellBranch extends StatelessWidget {
  const _ShellBranch({required this.visible, required this.child});

  final bool visible;
  final Widget child;

  /// A tab shows only in the upper half of its way, so the two tabs of a
  /// change, moving in opposite directions, never show together.
  static const _shown = Interval(0.5, 1, curve: Curves.easeOut);

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.of(context, AppDurations.medium);
    return AnimatedScale(
      scale: visible ? 1 : 0.96,
      duration: duration,
      curve: Curves.easeOutCubic,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: visible ? 1 : 0),
        duration: duration,
        builder: (context, position, child) =>
            Opacity(opacity: _shown.transform(position), child: child),
        child: ExcludeFocus(
          excluding: !visible,
          child: IgnorePointer(
            ignoring: !visible,
            child: TickerMode(enabled: visible, child: child),
          ),
        ),
      ),
    );
  }
}
