import 'package:flutter/material.dart';

/// Hides the current page before the next one appears, so two see-through
/// pages never show on top of each other.
class FadeThroughTransitionsBuilder extends PageTransitionsBuilder {
  const FadeThroughTransitionsBuilder();

  static const double _handover = 0.35;

  static final _enter = CurveTween(
    curve: const Interval(_handover, 1, curve: Curves.easeOut),
  );
  static final _leave = Tween<double>(
    begin: 1,
    end: 0,
  ).chain(CurveTween(curve: const Interval(0, _handover)));

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => FadeTransition(
    opacity: animation.drive(_enter),
    child: FadeTransition(
      opacity: secondaryAnimation.drive(_leave),
      child: child,
    ),
  );
}
