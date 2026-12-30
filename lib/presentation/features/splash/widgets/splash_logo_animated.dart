import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/app_ready/app_ready_scope.dart';
import '../../../../core/utils/device_detector.dart';
import '../../../../core/utils/responsive.dart';
import '../../../theme/app_theme.dart';
import '../../../theme/header_logo_layout.dart';
import '../../../widgets/adaptive/adaptive_scaffold.dart';
import '../../../widgets/app_logo.dart';

/// Shrinks the logo from the centre into the Home header while the
/// background fades out, then calls [onAnimationComplete].
class SplashLogoAnimated extends StatefulWidget {
  const SplashLogoAnimated({super.key, required this.onAnimationComplete});

  static const duration = Duration(milliseconds: 800);

  final VoidCallback onAnimationComplete;

  @override
  State<SplashLogoAnimated> createState() => _SplashLogoAnimatedState();
}

class _SplashLogoAnimatedState extends State<SplashLogoAnimated>
    with SingleTickerProviderStateMixin {
  static const _curve = AppCurves.enter;

  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(vsync: this, duration: SplashLogoAnimated.duration)
          ..addStatusListener((status) {
            if (status.isCompleted) widget.onAnimationComplete();
          });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_controller.isDismissed) return;
    if (AppMotion.reduced(context)) {
      // Completing calls back into the parent, which is building this widget.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _controller.value = 1;
      });
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final layout = ResponsiveLayout.of(context);
    final headerLogo = HeaderLogoLayout.of(layout);
    // Prefer the exact live layout rectangle of the Home header logo so the
    // flying splash logo lands pixel-perfectly with zero jump or double-logo.
    Rect targetRect;
    final headerBox = AppReadyScope.maybeRead(
      context,
    )?.headerLogoKey.currentContext?.findRenderObject();
    if (headerBox is RenderBox && headerBox.hasSize && headerBox.attached) {
      targetRect = headerBox.localToGlobal(Offset.zero) & headerBox.size;
    } else {
      final left = DeviceDetector.isLeanback(context)
          ? math.max(
              layout.stillMargin,
              AdaptiveScaffold.leanbackContentInset + AppSpacing.sm,
            )
          : layout.stillMargin;
      targetRect =
          Offset(left, layout.headerTop + headerLogo.top) & headerLogo.size;
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _curve.transform(_controller.value);
        final backgroundOpacity = 1 - const Interval(0.5, 1).transform(t);
        final logoSize = Size.lerp(
          HeaderLogoLayout.splashSize,
          targetRect.size,
          t,
        )!;
        final centred = Alignment.center.inscribe(logoSize, Offset.zero & size);
        final logo =
            Offset.lerp(centred.topLeft, targetRect.topLeft, t)! & logoSize;
        return Stack(
          children: [
            Positioned.fill(
              child: ColoredBox(
                color: AppColors.background.withValues(
                  alpha: backgroundOpacity,
                ),
              ),
            ),
            Positioned.fromRect(
              rect: logo,
              child: ClipRect(
                child: AppLogo(width: logo.width, height: logo.height),
              ),
            ),
          ],
        );
      },
    );
  }
}
