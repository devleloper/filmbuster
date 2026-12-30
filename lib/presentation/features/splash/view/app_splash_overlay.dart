import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';

import '../../../../core/app_ready/app_ready_scope.dart';
import '../widgets/splash_logo_animated.dart';
import '../widgets/splash_logo_static.dart';

/// Covers the app with the logo until Home has content, then moves the logo
/// into the Home header ONCE per app launch. Mode switches (Demo <-> Cinema)
/// rebuild the subtree underneath without ever replaying the splash.
class AppSplashOverlay extends StatefulWidget {
  const AppSplashOverlay({super.key, required this.child});

  final Widget? child;

  @override
  State<AppSplashOverlay> createState() => _AppSplashOverlayState();
}

class _AppSplashOverlayState extends State<AppSplashOverlay> {
  static const _maxWait = Duration(seconds: 3);

  Timer? _deadline;
  bool _overlayVisible = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => FlutterNativeSplash.remove(),
    );
    if (AppReadyScope.read(context).splashComplete) {
      _overlayVisible = false;
      return;
    }
    _deadline = Timer(_maxWait, () {
      if (mounted) AppReadyScope.read(context).markReady();
    });
  }

  @override
  void dispose() {
    _deadline?.cancel();
    super.dispose();
  }

  void _onLogoAnimationComplete() {
    AppReadyScope.read(context).markSplashComplete();
    if (mounted) setState(() => _overlayVisible = false);
  }

  @override
  Widget build(BuildContext context) {
    final appReady = AppReadyScope.of(context);
    final showOverlay = _overlayVisible && !appReady.splashComplete;
    return Stack(
      fit: StackFit.expand,
      children: [
        ?widget.child,
        if (showOverlay)
          IgnorePointer(
            child: appReady.ready
                ? SplashLogoAnimated(
                    onAnimationComplete: _onLogoAnimationComplete,
                  )
                : const SplashLogoStatic(),
          ),
      ],
    );
  }
}
