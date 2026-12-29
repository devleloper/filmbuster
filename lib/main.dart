import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:go_router/go_router.dart';
import 'package:media_kit/media_kit.dart';

import 'core/app_ready/app_ready_notifier.dart';
import 'core/app_ready/app_ready_scope.dart';
import 'core/config/app_config.dart';
import 'core/di/injector.dart';
import 'core/error/uncaught_error_handlers.dart';
import 'core/licenses/third_party_licenses.dart';
import 'core/mode/app_mode_controller.dart';
import 'core/router/app_router.dart';
import 'core/utils/device_detector.dart';
import 'l10n/l10n.dart';
import 'presentation/features/splash/view/app_splash_overlay.dart';
import 'presentation/theme/app_theme.dart';
import 'presentation/widgets/window/window_frame.dart';

void main() => runInUncaughtErrorZone(_start);

Future<void> _start() async {
  final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  installUncaughtErrorHandlers();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  registerThirdPartyLicenses();
  final modeController = await bootstrapDependencies();
  MediaKit.ensureInitialized();
  final directionalNavigation =
      AppConfig.forceLeanback || await DeviceDetector.detectTelevision();

  runApp(
    FilmbusterApp(
      appReadyNotifier: AppReadyNotifier(),
      modeController: modeController,
      directionalNavigation: directionalNavigation,
    ),
  );
}

class FilmbusterApp extends StatefulWidget {
  const FilmbusterApp({
    super.key,
    required this.appReadyNotifier,
    this.router,
    this.modeController,
    this.directionalNavigation = false,
  });

  final AppReadyNotifier appReadyNotifier;
  final GoRouter? router;
  final AppModeController? modeController;
  final bool directionalNavigation;

  @override
  State<FilmbusterApp> createState() => _FilmbusterAppState();
}

class _FilmbusterAppState extends State<FilmbusterApp>
    with WidgetsBindingObserver {
  // Browsers scroll the page with the arrow keys; the app moves focus with
  // them everywhere, so a keyboard or a remote drives it the same way.
  static const Map<ShortcutActivator, Intent> _arrowKeysMoveFocus = {
    SingleActivator(LogicalKeyboardKey.arrowUp): DirectionalFocusIntent(
      TraversalDirection.up,
    ),
    SingleActivator(LogicalKeyboardKey.arrowDown): DirectionalFocusIntent(
      TraversalDirection.down,
    ),
    SingleActivator(LogicalKeyboardKey.arrowLeft): DirectionalFocusIntent(
      TraversalDirection.left,
    ),
    SingleActivator(LogicalKeyboardKey.arrowRight): DirectionalFocusIntent(
      TraversalDirection.right,
    ),
  };

  GoRouter? _ownedRouter;
  int _lastGeneration = -1;

  GoRouter get _activeRouter => widget.router ?? _ownedRouter!;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lastGeneration = widget.modeController?.scopeGeneration ?? 0;
    if (widget.router == null) {
      _ownedRouter = buildRouter();
    }
    widget.modeController?.addListener(_onModeChanged);
  }

  @override
  void didUpdateWidget(FilmbusterApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.modeController != oldWidget.modeController) {
      oldWidget.modeController?.removeListener(_onModeChanged);
      widget.modeController?.addListener(_onModeChanged);
      _lastGeneration = widget.modeController?.scopeGeneration ?? 0;
    }
    if (widget.router != null && _ownedRouter != null) {
      _ownedRouter!.dispose();
      _ownedRouter = null;
    } else if (widget.router == null && _ownedRouter == null) {
      _ownedRouter = buildRouter();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.modeController?.onAppResumed();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.modeController?.removeListener(_onModeChanged);
    _ownedRouter?.dispose();
    super.dispose();
  }

  void _onModeChanged() {
    final controller = widget.modeController;
    if (controller == null) return;
    if (controller.scopeGeneration == _lastGeneration) return;
    _lastGeneration = controller.scopeGeneration;
    if (widget.router == null) {
      final previous = _ownedRouter;
      _ownedRouter = buildRouter();
      // Dispose the previous router after the rebuilt tree detaches it.
      WidgetsBinding.instance.addPostFrameCallback((_) => previous?.dispose());
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.modeController;
    final subtreeKey = controller == null
        ? null
        : ValueKey('${controller.mode.name}-${controller.scopeGeneration}');

    return AppReadyScope(
      notifier: widget.appReadyNotifier,
      child: KeyedSubtree(
        key: subtreeKey,
        child: MaterialApp.router(
          title: 'Filmbuster',
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(onGlass: WindowFrame.isGlass),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: _activeRouter,
          shortcuts: {...WidgetsApp.defaultShortcuts, ..._arrowKeysMoveFocus},
          builder: (context, child) {
            final app = WindowFrame(child: AppSplashOverlay(child: child));
            if (!widget.directionalNavigation) return app;
            return MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(navigationMode: NavigationMode.directional),
              child: app,
            );
          },
        ),
      ),
    );
  }
}
