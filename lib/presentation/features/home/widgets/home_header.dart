import 'package:flutter/widgets.dart';

import '../../../../core/app_ready/app_ready_scope.dart';
import '../../../../core/utils/responsive.dart';
import '../../../theme/app_theme.dart';
import '../../../theme/header_logo_layout.dart';
import '../../../widgets/app_logo.dart';

/// Logo and mode switch. The switch goes under the logo where large text
/// leaves no room beside it.
class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key, required this.modeSwitch, this.onRefresh});

  final Widget modeSwitch;

  /// Retained for backward compatibility with callers; Refresh is handled via
  /// pull-to-refresh and Settings.
  final VoidCallback? onRefresh;

  static const double _phoneTrailingMargin = 24;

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
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: compact ? WrapAlignment.spaceBetween : WrapAlignment.start,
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
    );
  }
}

class _HeaderLogo extends StatelessWidget {
  const _HeaderLogo();

  @override
  Widget build(BuildContext context) {
    final appReady = AppReadyScope.of(context);
    final logo = HeaderLogoLayout.of(ResponsiveLayout.of(context));
    return Padding(
      padding: EdgeInsets.only(top: logo.top),
      child: SizedBox.fromSize(
        key: appReady.headerLogoKey,
        size: logo.size,
        // The box stays empty until the splash hands the logo over.
        child: appReady.splashComplete
            ? AppLogo(width: logo.size.width, height: logo.size.height)
            : null,
      ),
    );
  }
}
