import 'package:flutter/widgets.dart';

import '../../../../core/app_ready/app_ready_scope.dart';
import '../../../../core/utils/responsive.dart';
import '../../../theme/app_theme.dart';
import '../../../theme/header_logo_layout.dart';
import '../../../widgets/app_logo.dart';
import 'home_actions.dart';

/// Logo, mode switch and, on wide windows, the page actions. The switch goes
/// under the logo where large text leaves no room beside it.
class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key, required this.modeSwitch, this.onRefresh});

  final Widget modeSwitch;

  /// Null hides the refresh button.
  final VoidCallback? onRefresh;

  static const double _phoneTrailingMargin = 18;

  /// The tap area of the switch is this much taller than its track.
  static const double _switchInset = 2;

  @override
  Widget build(BuildContext context) {
    final layout = ResponsiveLayout.of(context);
    final compact = layout.isCompact;
    return Padding(
      padding: EdgeInsets.only(
        left: layout.stillMargin,
        top: layout.headerTop - _switchInset,
        right: compact ? _phoneTrailingMargin : AppSpacing.giant,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Wrap(
              alignment: compact
                  ? WrapAlignment.spaceBetween
                  : WrapAlignment.start,
              spacing: compact ? AppSpacing.sm : 36,
              runSpacing: AppSpacing.sm,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: _switchInset),
                  child: _HeaderLogo(),
                ),
                modeSwitch,
              ],
            ),
          ),
          if (!compact)
            Padding(
              padding: const EdgeInsets.only(top: _switchInset),
              child: HomeActions.header(onRefresh: onRefresh),
            ),
        ],
      ),
    );
  }
}

class _HeaderLogo extends StatelessWidget {
  const _HeaderLogo();

  @override
  Widget build(BuildContext context) {
    final logo = HeaderLogoLayout.of(ResponsiveLayout.of(context));
    return Padding(
      padding: EdgeInsets.only(top: logo.top),
      child: SizedBox.fromSize(
        size: logo.size,
        // The box stays empty until the splash hands the logo over.
        child: AppReadyScope.of(context).splashComplete
            ? AppLogo(width: logo.size.width, height: logo.size.height)
            : null,
      ),
    );
  }
}
