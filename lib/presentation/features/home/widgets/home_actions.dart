import 'dart:math' as math;

import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_icon_button.dart';
import '../../../widgets/glass_surface.dart';
import '../../../widgets/navigation/glass_nav_bar.dart';

/// Refresh and About: side by side in the header, or on both sides of the
/// navigation bar on phones.
class HomeActions extends StatelessWidget {
  const HomeActions.header({super.key, this.onRefresh}) : _docked = false;

  const HomeActions.dock({super.key, this.onRefresh}) : _docked = true;

  /// Null hides the refresh button.
  final VoidCallback? onRefresh;
  final bool _docked;

  static const double _dockMargin = AppSpacing.sm;

  /// Centres the buttons on the bar, whose space the page sees as padding.
  static double _dockBottom(BuildContext context) => math.max(
    _dockMargin,
    MediaQuery.paddingOf(context).bottom -
        AppSpacing.lg -
        (GlassNavBar.barHeight + AppIconButton.glassSize) / 2,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tint = _docked ? GlassTint.dense : GlassTint.clear;
    final refresh = onRefresh == null
        ? null
        : AppIconButton.glass(
            icon: Icons.refresh,
            tint: tint,
            semanticLabel: l10n.homeRefresh,
            onPressed: onRefresh,
          );
    final about = AppIconButton.glass(
      icon: Icons.info_outline,
      tint: tint,
      semanticLabel: l10n.navAbout,
      onPressed: () => context.push(AppRoutes.about),
    );
    if (!_docked) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.xxs,
        children: [?refresh, about],
      );
    }
    return Padding(
      padding: EdgeInsets.fromLTRB(
        _dockMargin,
        0,
        _dockMargin,
        _dockBottom(context),
      ),
      child: Row(children: [?refresh, const Spacer(), about]),
    );
  }
}
