import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart' show Icons, kMinInteractiveDimension;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../../core/utils/device_detector.dart';
import '../../core/utils/responsive.dart';
import '../../domain/models/app_mode.dart';
import '../../l10n/l10n.dart';
import '../theme/app_theme.dart';
import 'app_focusable.dart';
import 'feedback/app_loading_indicator.dart';

/// Segmented Demo / Cinema mode switch with a sliding yellow thumb, status
/// glyph when Cinema has no server, and full keyboard/D-pad traversal.
class AppModeSwitch extends StatefulWidget {
  const AppModeSwitch({
    super.key,
    required this.mode,
    required this.onChanged,
    this.serverConnected = true,
    this.serverHost,
    this.onServerTap,
    this.isSwitching = false,
    this.demoFocusNode,
    this.cinemaFocusNode,
  });

  /// Currently active mode.
  final AppMode mode;

  /// Called when the user activates the unselected segment.
  final ValueChanged<AppMode> onChanged;

  /// Whether Cinema mode currently has a reachable server.
  final bool serverConnected;

  /// Connected server host shown in the Cinema semantics hint.
  final String? serverHost;

  /// Called when Cinema is already selected without a server and activated.
  final VoidCallback? onServerTap;

  /// Keeps the thumb on [mode], shows a spinner in the target segment, and
  /// makes both segments inert until the switch completes.
  final bool isSwitching;

  final FocusNode? demoFocusNode;
  final FocusNode? cinemaFocusNode;

  @override
  State<AppModeSwitch> createState() => _AppModeSwitchState();
}

class _AppModeSwitchState extends State<AppModeSwitch> {
  bool _demoHovered = false;
  bool _cinemaHovered = false;

  @override
  void didUpdateWidget(AppModeSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isSwitching && (_demoHovered || _cinemaHovered)) {
      _demoHovered = false;
      _cinemaHovered = false;
    }
  }

  TextStyle _labelStyle(BuildContext context) {
    final r = ResponsiveLayout.of(context);
    final isCompactTouch =
        DeviceDetector.inputKindOf(context) == InputKind.touch &&
        r.breakpoint == ResponsiveBreakpoint.compact;
    return isCompactTouch
        ? AppTextStyles.captionStrong
        : r.scaleText(AppTextStyles.labelMedium);
  }

  double _glyphSize(BuildContext context) {
    final r = ResponsiveLayout.of(context);
    final isCompactTouch =
        DeviceDetector.inputKindOf(context) == InputKind.touch &&
        r.breakpoint == ResponsiveBreakpoint.compact;
    return isCompactTouch ? AppSizes.iconSm : r.scaled(AppSizes.iconSm);
  }

  @override
  Widget build(BuildContext context) {
    final targetProgress = widget.mode == AppMode.demo ? 0.0 : 1.0;
    final duration = AppMotion.of(context, AppDurations.fast);
    final baseStyle = _labelStyle(context);
    final glyphSize = _glyphSize(context);
    final switching = widget.isSwitching;
    final switchingToDemo = switching && widget.mode == AppMode.cinema;
    final switchingToCinema = switching && widget.mode == AppMode.demo;
    final showNoServerGlyph =
        widget.mode == AppMode.cinema && !widget.serverConnected;

    final demoSelected = widget.mode == AppMode.demo;
    final cinemaSelected = widget.mode == AppMode.cinema;
    final cinemaNoServerAction =
        cinemaSelected && !widget.serverConnected && widget.onServerTap != null;

    final l10n = context.l10n;
    final demoLabel = switchingToDemo ? l10n.modeDemoSwitching : l10n.modeDemo;
    final demoHint = switching
        ? null
        : demoSelected
        ? l10n.modeDemoSelectedHint
        : l10n.modeDemoSwitchHint;

    final cinemaLabel = switchingToCinema
        ? l10n.modeCinemaSwitching
        : showNoServerGlyph
        ? l10n.modeCinemaNotConnected
        : l10n.modeCinema;
    final cinemaHint = switching
        ? null
        : !cinemaSelected
        ? l10n.modeCinemaSwitchHint
        : !widget.serverConnected
        ? l10n.modeCinemaNotConnectedHint
        : widget.serverHost != null
        ? l10n.modeCinemaConnectedHint(widget.serverHost!)
        : null;

    return Semantics(
      container: true,
      label: 'App mode',
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: targetProgress),
        duration: duration,
        curve: AppCurves.emphasized,
        builder: (context, progress, _) {
          final demoUnselectedColor = _demoHovered && !switching
              ? AppColors.textPrimary
              : AppColors.textSecondary;
          final cinemaUnselectedColor = _cinemaHovered && !switching
              ? AppColors.textPrimary
              : AppColors.textSecondary;

          final demoColor = Color.lerp(
            AppColors.black,
            demoUnselectedColor,
            progress,
          )!;
          final cinemaColor = Color.lerp(
            cinemaUnselectedColor,
            AppColors.black,
            progress,
          )!;

          return _SlidingPillLayout(
            progress: progress,
            trackPadding: AppSpacing.xxxs,
            minHitSize: kMinInteractiveDimension,
            textDirection: Directionality.of(context),
            children: [
              const DecoratedBox(
                decoration: ShapeDecoration(
                  color: AppColors.glassSurfaceStrong,
                  shape: StadiumBorder(
                    side: BorderSide(color: AppColors.borderStrong),
                  ),
                ),
              ),
              const DecoratedBox(
                decoration: ShapeDecoration(
                  color: AppColors.primaryYellow,
                  shape: StadiumBorder(),
                ),
              ),
              _ModeSegment(
                label: l10n.modeDemo,
                semanticLabel: demoLabel,
                semanticHint: demoHint,
                selected: demoSelected,
                hovered: _demoHovered && !demoSelected && !switching,
                showSpinner: switchingToDemo,
                textStyle: baseStyle.copyWith(color: demoColor),
                focusNode: widget.demoFocusNode,
                interactive: !demoSelected,
                onPressed: switching
                    ? null
                    : demoSelected
                    ? _noop
                    : () => widget.onChanged(AppMode.demo),
                onHoverChanged: switching
                    ? null
                    : (hovered) => setState(() => _demoHovered = hovered),
              ),
              _ModeSegment(
                label: l10n.modeCinema,
                semanticLabel: cinemaLabel,
                semanticHint: cinemaHint,
                selected: cinemaSelected,
                hovered: _cinemaHovered && !cinemaSelected && !switching,
                showSpinner: switchingToCinema,
                showStatusGlyph: showNoServerGlyph,
                statusGlyphSize: glyphSize,
                textStyle: baseStyle.copyWith(color: cinemaColor),
                focusNode: widget.cinemaFocusNode,
                interactive: !cinemaSelected || cinemaNoServerAction,
                onPressed: switching
                    ? null
                    : !cinemaSelected
                    ? () => widget.onChanged(AppMode.cinema)
                    : cinemaNoServerAction
                    ? widget.onServerTap
                    : _noop,
                onHoverChanged: switching
                    ? null
                    : (hovered) => setState(() => _cinemaHovered = hovered),
              ),
            ],
          );
        },
      ),
    );
  }
}

void _noop() {}

class _ModeSegment extends StatelessWidget {
  const _ModeSegment({
    required this.label,
    required this.semanticLabel,
    required this.semanticHint,
    required this.selected,
    required this.hovered,
    required this.showSpinner,
    required this.textStyle,
    required this.interactive,
    required this.onPressed,
    required this.onHoverChanged,
    this.showStatusGlyph = false,
    this.statusGlyphSize = AppSizes.iconSm,
    this.focusNode,
  });

  final String label;
  final String semanticLabel;
  final String? semanticHint;
  final bool selected;
  final bool hovered;
  final bool showSpinner;
  final bool showStatusGlyph;
  final double statusGlyphSize;
  final TextStyle textStyle;
  final bool interactive;
  final VoidCallback? onPressed;
  final ValueChanged<bool>? onHoverChanged;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final labelRow = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, softWrap: false, style: textStyle),
          if (showStatusGlyph) ...[
            const SizedBox(width: AppSpacing.xxs),
            Icon(
              Icons.cloud_off_rounded,
              size: statusGlyphSize,
              applyTextScaling: true,
              color: textStyle.color,
            ),
          ],
        ],
      ),
    );

    final pillContent = FittedBox(
      fit: BoxFit.scaleDown,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Opacity(opacity: showSpinner ? 0 : 1, child: labelRow),
          if (showSpinner) const AppLoadingIndicator.small(),
        ],
      ),
    );

    return AppFocusable(
      onPressed: onPressed,
      selected: selected,
      semanticLabel: semanticLabel,
      semanticHint: semanticHint,
      focusNode: focusNode,
      borderRadius: AppRadius.pillAll,
      pressedScale: interactive ? AppFocus.pressScale : 1,
      mouseCursor: interactive
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onShowHoverHighlight: onHoverChanged,
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: DecoratedBox(
          decoration: hovered
              ? const ShapeDecoration(
                  color: AppColors.border,
                  shape: StadiumBorder(),
                )
              : const BoxDecoration(),
          child: pillContent,
        ),
      ),
    );
  }
}

/// Lays out track, sliding yellow thumb, and the two segments in a single pass
/// so unequal label widths animate without frame lag and hit targets stay at
/// least [minHitSize] dp tall.
class _SlidingPillLayout extends MultiChildRenderObjectWidget {
  const _SlidingPillLayout({
    required this.progress,
    required this.trackPadding,
    required this.minHitSize,
    required this.textDirection,
    required super.children,
  });

  final double progress;
  final double trackPadding;
  final double minHitSize;
  final TextDirection textDirection;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSlidingPillLayout(
        progress: progress,
        trackPadding: trackPadding,
        minHitSize: minHitSize,
        textDirection: textDirection,
      );

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSlidingPillLayout renderObject,
  ) {
    renderObject
      ..progress = progress
      ..trackPadding = trackPadding
      ..minHitSize = minHitSize
      ..textDirection = textDirection;
  }
}

class _SlidingPillParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderSlidingPillLayout extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _SlidingPillParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _SlidingPillParentData> {
  _RenderSlidingPillLayout({
    required double progress,
    required double trackPadding,
    required double minHitSize,
    required TextDirection textDirection,
  }) : _progress = progress,
       _trackPadding = trackPadding,
       _minHitSize = minHitSize,
       _textDirection = textDirection;

  double _progress;
  set progress(double value) {
    if (_progress == value) return;
    _progress = value;
    markNeedsLayout();
  }

  double _trackPadding;
  set trackPadding(double value) {
    if (_trackPadding == value) return;
    _trackPadding = value;
    markNeedsLayout();
  }

  double _minHitSize;
  set minHitSize(double value) {
    if (_minHitSize == value) return;
    _minHitSize = value;
    markNeedsLayout();
  }

  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (_textDirection == value) return;
    _textDirection = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _SlidingPillParentData) {
      child.parentData = _SlidingPillParentData();
    }
  }

  (RenderBox track, RenderBox thumb, RenderBox first, RenderBox second)
  get _slots {
    final track = firstChild!;
    final thumb = childAfter(track)!;
    final first = childAfter(thumb)!;
    final second = childAfter(first)!;
    return (track, thumb, first, second);
  }

  @override
  double computeMinIntrinsicWidth(double height) {
    final (_, _, first, second) = _slots;
    final w1 = math.max(_minHitSize, first.getMinIntrinsicWidth(height));
    final w2 = math.max(_minHitSize, second.getMinIntrinsicWidth(height));
    return w1 + w2 + 2 * _trackPadding;
  }

  @override
  double computeMaxIntrinsicWidth(double height) {
    final (_, _, first, second) = _slots;
    final w1 = math.max(_minHitSize, first.getMaxIntrinsicWidth(height));
    final w2 = math.max(_minHitSize, second.getMaxIntrinsicWidth(height));
    return w1 + w2 + 2 * _trackPadding;
  }

  @override
  double computeMinIntrinsicHeight(double width) {
    final (_, _, first, second) = _slots;
    final h = math.max(
      first.getMinIntrinsicHeight(width),
      second.getMinIntrinsicHeight(width),
    );
    return math.max(_minHitSize, h + 2 * _trackPadding);
  }

  @override
  double computeMaxIntrinsicHeight(double width) =>
      computeMinIntrinsicHeight(width);

  @override
  void performLayout() {
    final (track, thumb, first, second) = _slots;
    final loose = BoxConstraints(
      minWidth: _minHitSize,
      maxWidth: constraints.maxWidth.isFinite
          ? math.max(_minHitSize, constraints.maxWidth - 2 * _trackPadding)
          : double.infinity,
      maxHeight: constraints.maxHeight,
    );

    final firstRaw = first.getDryLayout(loose);
    final secondRaw = second.getDryLayout(loose);

    var firstWidth = math.max(_minHitSize, firstRaw.width);
    var secondWidth = math.max(_minHitSize, secondRaw.width);
    final rawTotal = firstWidth + secondWidth;
    final maxInnerWidth = constraints.maxWidth.isFinite
        ? math.max(0.0, constraints.maxWidth - 2 * _trackPadding)
        : double.infinity;

    if (rawTotal > maxInnerWidth && rawTotal > 0) {
      final scale = maxInnerWidth / rawTotal;
      firstWidth *= scale;
      secondWidth *= scale;
    }

    final pillHeight = math.max(firstRaw.height, secondRaw.height);
    final trackHeight = pillHeight + 2 * _trackPadding;
    final totalHeight = math.max(_minHitSize, trackHeight);
    final totalWidth = firstWidth + secondWidth + 2 * _trackPadding;

    // Give each segment the full hit height so its semantics rect stays >= 48 dp.
    first.layout(
      BoxConstraints.tight(Size(firstWidth, totalHeight)),
      parentUsesSize: true,
    );
    second.layout(
      BoxConstraints.tight(Size(secondWidth, totalHeight)),
      parentUsesSize: true,
    );

    track.layout(
      BoxConstraints.tight(Size(totalWidth, trackHeight)),
      parentUsesSize: true,
    );

    final isRtl = _textDirection == TextDirection.rtl;
    final firstX = isRtl ? _trackPadding + secondWidth : _trackPadding;
    final secondX = isRtl ? _trackPadding : _trackPadding + firstWidth;

    final thumbWidth = lerpDouble(firstWidth, secondWidth, _progress)!;
    final thumbX = lerpDouble(firstX, secondX, _progress)!;
    thumb.layout(
      BoxConstraints.tight(Size(thumbWidth, pillHeight)),
      parentUsesSize: true,
    );

    (track.parentData! as _SlidingPillParentData).offset = Offset(
      0,
      (totalHeight - trackHeight) / 2,
    );
    (thumb.parentData! as _SlidingPillParentData).offset = Offset(
      thumbX,
      (totalHeight - pillHeight) / 2,
    );
    (first.parentData! as _SlidingPillParentData).offset = Offset(firstX, 0);
    (second.parentData! as _SlidingPillParentData).offset = Offset(secondX, 0);

    size = constraints.constrain(Size(totalWidth, totalHeight));
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final (_, _, first, second) = _slots;
    for (final child in [second, first]) {
      final offset = (child.parentData! as _SlidingPillParentData).offset;
      final isHit = result.addWithPaintOffset(
        offset: offset,
        position: position,
        hitTest: (result, transformed) =>
            child.hitTest(result, position: transformed),
      );
      if (isHit) return true;
    }
    return false;
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
}
