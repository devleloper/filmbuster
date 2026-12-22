import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../theme/app_theme.dart';
import 'key_repeat_activator.dart';

/// What the pointer and focus are doing to an [AppFocusable].
typedef AppFocusableState = ({bool pressed, bool hovered, bool focused});

typedef AppFocusableBuilder =
    Widget Function(
      BuildContext context,
      AppFocusableState state,
      Widget? child,
    );

/// Focus, keyboard and D-pad activation, semantics and the focus ring for a
/// custom control.
///
/// A null [onPressed] disables the control and removes it from the focus
/// order, except under [NavigationMode.directional], where it stays reachable.
class AppFocusable extends StatefulWidget {
  const AppFocusable({
    super.key,
    required this.onPressed,
    this.child,
    this.builder,
    this.semanticLabel,
    this.semanticHint,
    this.checked,
    this.inMutuallyExclusiveGroup,
    this.selected,
    this.link = false,
    this.focusNode,
    this.autofocus = false,
    this.borderRadius = AppRadius.controlAll,
    this.pressedScale = AppFocus.pressScale,
    this.highlightedScale = 1,
    this.mouseCursor,
    this.onShowHoverHighlight,
  }) : assert(child != null || builder != null);

  final VoidCallback? onPressed;
  final Widget? child;

  /// Builds the control for its current state around [child].
  final AppFocusableBuilder? builder;

  /// Replaces the text of [child] for screen readers.
  final String? semanticLabel;
  final String? semanticHint;

  /// Makes the control a checkable option when non-null.
  final bool? checked;

  /// Overrides whether [checked] belongs to a mutually exclusive group;
  /// defaults to `true` when [checked] is non-null.
  final bool? inMutuallyExclusiveGroup;

  /// Marks the control as one of a set of tabs when non-null.
  final bool? selected;

  /// Announces the control as a link instead of a button.
  final bool link;

  final FocusNode? focusNode;
  final bool autofocus;

  /// Corner radii of the focus ring.
  final BorderRadius borderRadius;

  /// Scale while a pointer is down; 1 turns the press feedback off.
  final double pressedScale;

  /// Scale while the pointer is over the control or it shows the focus ring.
  /// Neighbours do not move.
  final double highlightedScale;

  /// Overrides the hover cursor when enabled.
  final MouseCursor? mouseCursor;

  /// Notifies when pointer hover enters or leaves this control.
  final ValueChanged<bool>? onShowHoverHighlight;

  @override
  State<AppFocusable> createState() => _AppFocusableState();
}

class _AppFocusableState extends State<AppFocusable> {
  static const _activationKeys = [
    LogicalKeyboardKey.enter,
    LogicalKeyboardKey.numpadEnter,
    LogicalKeyboardKey.space,
    LogicalKeyboardKey.select,
    LogicalKeyboardKey.gameButtonA,
  ];

  // Bound here rather than inherited from WidgetsApp, so a screen-level
  // shortcut (the player maps Space and Enter to play/pause) cannot take
  // activation away from the focused control. A held key activates once, and
  // its repeats stop here instead of reaching that shortcut.
  static final _activationShortcuts = <ShortcutActivator, Intent>{
    for (final key in _activationKeys) ...{
      SingleActivator(key, includeRepeats: false): const ActivateIntent(),
      KeyRepeatActivator(key): const DoNothingIntent(),
    },
  };

  late final _actions = <Type, Action<Intent>>{
    ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: _activate),
  };

  bool _pressed = false;
  bool _hovered = false;
  bool _showFocusRing = false;

  bool get _enabled => widget.onPressed != null;

  void _activate(ActivateIntent intent) => widget.onPressed?.call();

  void _setPressed(bool pressed) {
    if (_pressed != pressed) setState(() => _pressed = pressed);
  }

  double get _scale {
    if (_pressed && _enabled) return widget.pressedScale;
    if (_showFocusRing || (_hovered && _enabled)) {
      return widget.highlightedScale;
    }
    return 1;
  }

  Duration get _scaleDuration {
    if (_pressed) return AppDurations.press;
    return widget.highlightedScale == 1
        ? AppDurations.release
        : AppDurations.hover;
  }

  void _setHovered(bool hovered) {
    setState(() => _hovered = hovered);
    widget.onShowHoverHighlight?.call(hovered);
  }

  Widget _content(BuildContext context) {
    final builder = widget.builder;
    if (builder == null) return widget.child!;
    return builder(context, (
      pressed: _pressed && _enabled,
      hovered: _hovered && _enabled,
      focused: _showFocusRing,
    ), widget.child);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = _enabled;
    final checked = widget.checked;

    return Semantics(
      container: true,
      button: checked == null && !widget.link,
      link: widget.link,
      checked: checked,
      inMutuallyExclusiveGroup: checked != null
          ? (widget.inMutuallyExclusiveGroup ?? true)
          : null,
      selected: widget.selected,
      enabled: enabled,
      label: widget.semanticLabel,
      hint: widget.semanticHint,
      onTap: widget.onPressed,
      child: FocusableActionDetector(
        enabled: enabled,
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        shortcuts: _activationShortcuts,
        actions: _actions,
        mouseCursor: enabled
            ? (widget.mouseCursor ?? SystemMouseCursors.click)
            : MouseCursor.defer,
        onShowFocusHighlight: (show) => setState(() => _showFocusRing = show),
        onShowHoverHighlight: _setHovered,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTapDown: enabled ? (_) => _setPressed(true) : null,
          onTapUp: enabled ? (_) => _setPressed(false) : null,
          onTapCancel: enabled ? () => _setPressed(false) : null,
          onTap: widget.onPressed,
          child: AnimatedScale(
            scale: _scale,
            duration: AppMotion.of(context, _scaleDuration),
            curve: AppCurves.enter,
            child: CustomPaint(
              foregroundPainter: _showFocusRing
                  ? _FocusRingPainter(widget.borderRadius)
                  : null,
              child: ExcludeSemantics(
                excluding: widget.semanticLabel != null,
                child: _content(context),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Paints the focus ring just outside [bounds], for custom painters that draw
/// their own focus target, such as a slider thumb.
void paintFocusRing(Canvas canvas, RRect bounds) {
  canvas
    ..drawRRect(
      bounds.inflate(AppFocus.haloWidth / 2),
      _stroke(AppFocus.haloColor, AppFocus.haloWidth),
    )
    ..drawRRect(
      bounds.inflate(AppFocus.haloWidth + AppFocus.ringWidth / 2),
      _stroke(AppFocus.ringColor, AppFocus.ringWidth),
    );
}

Paint _stroke(Color color, double width) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..color = color;

class _FocusRingPainter extends CustomPainter {
  const _FocusRingPainter(this.borderRadius);

  final BorderRadius borderRadius;

  @override
  void paint(Canvas canvas, Size size) =>
      paintFocusRing(canvas, borderRadius.toRRect(Offset.zero & size));

  @override
  bool shouldRepaint(_FocusRingPainter oldDelegate) =>
      oldDelegate.borderRadius != borderRadius;
}
