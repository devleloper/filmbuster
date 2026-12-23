import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/glass_sheet.dart';
import 'overlay/player_stage.dart';

/// Opens a menu for the control that owns [context]: a sheet under the video
/// on an upright phone, a panel next to the control elsewhere.
Future<void> showPlayerMenu(
  BuildContext context, {
  required String title,
  required Widget child,
}) {
  final sheet = GlassSheet(title: title, dense: true, child: child);
  final arrangement = PlayerStage.of(context).arrangement;
  if (arrangement == PlayerArrangement.portrait) {
    return showGlassModal<void>(
      context: context,
      barrierColor: AppColors.transparent,
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: _footOf(context)),
        child: sheet,
      ),
    );
  }

  final control = context.findRenderObject()! as RenderBox;
  final anchor = control.localToGlobal(Offset.zero) & control.size;
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: AppColors.transparent,
    transitionDuration: AppMotion.fade(context, AppDurations.dialogEnter),
    pageBuilder: (_, _, _) => CustomSingleChildLayout(
      delegate: _MenuPosition(anchor, arrangement),
      child: Material(type: MaterialType.transparency, child: sheet),
    ),
    transitionBuilder: (_, animation, _, child) => FadeTransition(
      opacity: CurvedAnimation(
        parent: animation,
        curve: AppCurves.enter,
        reverseCurve: AppCurves.exit,
      ),
      child: child,
    ),
  );
}

/// Room under the options of a sheet, so a thumb need not reach for the very
/// edge. The sheet itself keeps clear of the home indicator, or of the edge by
/// 10, which is a part of that room.
double _footOf(BuildContext context) {
  final keptBySheet = math.max(10, MediaQuery.viewPaddingOf(context).bottom);
  return math.max(0, 54 - keptBySheet).toDouble();
}

/// Puts the menu above its control and inside the window, which may have been
/// resized or turned since the menu opened.
class _MenuPosition extends SingleChildLayoutDelegate {
  const _MenuPosition(this.anchor, this.arrangement);

  final Rect anchor;
  final PlayerArrangement arrangement;

  static const double _wideWidth = 258;
  static const double _landscapeWidth = 236;
  static const double _landscapeEndInset = 54;
  static const double _landscapeGap = 40;
  static const double _wideGap = 58;

  /// The panel starts a little before its control.
  static const double _wideLead = 7;

  bool get _isWide => arrangement == PlayerArrangement.wide;

  double get _windowMargin => _isWide ? AppSpacing.xxl : AppSpacing.md;

  double get _gap => _isWide ? _wideGap : _landscapeGap;

  double _bottomIn(double windowHeight) =>
      math.min(anchor.top - _gap, windowHeight - _windowMargin);

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.tightFor(
        width: math.min(
          _isWide ? _wideWidth : _landscapeWidth,
          constraints.maxWidth - _windowMargin * 2,
        ),
      ).copyWith(
        maxHeight: math.max(
          0,
          _bottomIn(constraints.maxHeight) - _windowMargin,
        ),
      );

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final furthestLeft = size.width - childSize.width - _windowMargin;
    final left = _isWide
        ? anchor.left - _wideLead
        : size.width - _landscapeEndInset - childSize.width;
    return Offset(
      left.clamp(_windowMargin, math.max(_windowMargin, furthestLeft)),
      math.max(_windowMargin, _bottomIn(size.height) - childSize.height),
    );
  }

  @override
  bool shouldRelayout(_MenuPosition oldDelegate) =>
      oldDelegate.anchor != anchor || oldDelegate.arrangement != arrangement;
}
