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
import 'core/settings/app_settings_controller.dart';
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
      settingsController: resolveSettingsController(),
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
    this.settingsController,
    this.directionalNavigation = false,
  });

  final AppReadyNotifier appReadyNotifier;
  final GoRouter? router;
  final AppModeController? modeController;
  final AppSettingsController? settingsController;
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
  Locale? _lastLocale;
  bool _lastReduceMotion = false;

  GoRouter get _activeRouter => widget.router ?? _ownedRouter!;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lastGeneration = widget.modeController?.scopeGeneration ?? 0;
    _lastLocale = widget.settingsController?.locale;
    _lastReduceMotion = widget.settingsController?.reduceMotion ?? false;
    if (widget.router == null) {
      _ownedRouter = buildRouter();
    }
    widget.modeController?.addListener(_onModeChanged);
    widget.settingsController?.addListener(_onSettingsChanged);
  }

  @override
  void didUpdateWidget(FilmbusterApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.modeController != oldWidget.modeController) {
      oldWidget.modeController?.removeListener(_onModeChanged);
      widget.modeController?.addListener(_onModeChanged);
      _lastGeneration = widget.modeController?.scopeGeneration ?? 0;
    }
    if (widget.settingsController != oldWidget.settingsController) {
      oldWidget.settingsController?.removeListener(_onSettingsChanged);
      widget.settingsController?.addListener(_onSettingsChanged);
      _lastLocale = widget.settingsController?.locale;
      _lastReduceMotion = widget.settingsController?.reduceMotion ?? false;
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
    widget.settingsController?.removeListener(_onSettingsChanged);
    _ownedRouter?.dispose();
    super.dispose();
  }

  void _onSettingsChanged() {
    final settings = widget.settingsController;
    if (settings == null) return;
    // Only rebuild MaterialApp when app-wide locale or reduced-motion changes;
    // favorites and watch-history updates should not rebuild the root router.
    if (settings.locale == _lastLocale &&
        settings.reduceMotion == _lastReduceMotion) {
      return;
    }
    _lastLocale = settings.locale;
    _lastReduceMotion = settings.reduceMotion;
    setState(() {});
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
    final settings = widget.settingsController;
    final subtreeKey = controller == null
        ? null
        : ValueKey('${controller.mode.name}-${controller.scopeGeneration}');

    Widget buildApp() => AppReadyScope(
      notifier: widget.appReadyNotifier,
      child: KeyedSubtree(
        key: subtreeKey,
        child: MaterialApp.router(
          title: 'Filmbuster',
          debugShowCheckedModeBanner: false,
          locale: settings?.locale,
          theme: buildAppTheme(onGlass: WindowFrame.isGlass),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: _activeRouter,
          shortcuts: {...WidgetsApp.defaultShortcuts, ..._arrowKeysMoveFocus},
          builder: (context, child) {
            final app = WindowFrame(child: AppSplashOverlay(child: child));
            final reduceMotion = settings?.reduceMotion ?? false;
            if (!widget.directionalNavigation && !reduceMotion) return app;
            final media = MediaQuery.of(context);
            return MediaQuery(
              data: media.copyWith(
                navigationMode: widget.directionalNavigation
                    ? NavigationMode.directional
                    : media.navigationMode,
                disableAnimations: reduceMotion || media.disableAnimations,
              ),
              child: app,
            );
          },
        ),
      ),
    );

    return buildApp();
  }
}
