import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/app_ready/app_ready_scope.dart';
import '../../../../core/config/data_source_mode.dart';
import '../../../../core/di/injector.dart';
import '../../../../core/mode/app_mode_controller.dart';
import '../../../../core/settings/app_settings_controller.dart';
import '../../../../core/utils/device_detector.dart';
import '../../../../domain/models/app_mode.dart';
import '../../../../domain/repositories/app_preferences.dart';
import '../../../../domain/repositories/cinema_repository.dart';
import '../../../widgets/cinema/cinema_consent_modal.dart';
import '../../../widgets/cinema/connect_server_view.dart';
import '../../../widgets/cinema/self_host_explainer_modal.dart';
import '../bloc/home_cubit.dart';
import '../layouts/home_layout.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _officialConsentPromptScheduled = false;

  Future<void> _handleModeSelected(
    BuildContext context,
    AppModeController controller,
    AppMode target,
  ) async {
    if (target == AppMode.cinema) {
      if (controller.isCinemaBlockedOnWeb) {
        await showSelfHostExplainerModal(context);
        return;
      }
      if (!controller.hasCurrentConsent) {
        final accepted = await showCinemaConsentModal(context);
        if (!accepted || !context.mounted) return;
        await controller.acceptConsent();
      }
    }
    await controller.switchMode(target);
  }

  void _maybePromptOfficialOnboardingConsent(AppModeController controller) {
    if (_officialConsentPromptScheduled ||
        !controller.needsOfficialOnboardingConsent) {
      return;
    }
    _officialConsentPromptScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_runOfficialOnboardingConsent(controller));
    });
  }

  Future<void> _runOfficialOnboardingConsent(
    AppModeController controller,
  ) async {
    if (!mounted || !controller.needsOfficialOnboardingConsent) return;
    final accepted = await showCinemaConsentModal(context);
    if (!mounted) return;
    if (accepted) {
      await controller.acceptConsent();
      await controller.switchMode(AppMode.cinema);
    } else {
      await controller.declineOfficialOnboardingConsent();
    }
  }

  @override
  Widget build(BuildContext context) {
    final modeController = getIt.isRegistered<AppModeController>()
        ? getIt<AppModeController>()
        : null;
    final settingsController = getIt.isRegistered<AppSettingsController>()
        ? getIt<AppSettingsController>()
        : null;
    final prober = getIt.isRegistered<ServerProber>()
        ? getIt<ServerProber>()
        : null;
    final refresh = DeviceDetector.inputKindOf(context) == InputKind.touch
        ? HomeRefresh.pull
        : HomeRefresh.button;

    if (modeController == null) {
      final isDemo = getIt<DataSourceMode>() == DataSourceMode.demo;
      return BlocProvider(
        create: (_) => HomeCubit(getIt())..load(),
        child: BlocListener<HomeCubit, HomeState>(
          // The splash stays up until Home has something to show.
          listenWhen: (previous, current) => current is! HomeLoading,
          listener: (context, _) => AppReadyScope.read(context).markReady(),
          child: HomeLayout(
            isDemo: isDemo,
            refresh: refresh,
            autoplayShowcase: settingsController?.autoplayShowcase ?? true,
          ),
        ),
      );
    }

    final listenables = <Listenable>[modeController, ?settingsController];

    return ListenableBuilder(
      listenable: Listenable.merge(listenables),
      builder: (context, _) {
        _maybePromptOfficialOnboardingConsent(modeController);

        final isDemo = modeController.mode == AppMode.demo;
        final needsSetup = modeController.needsServerSetup && prober != null;
        final autoplayShowcase = settingsController?.autoplayShowcase ?? true;

        if (needsSetup) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) AppReadyScope.read(context).markReady();
          });
          final autoManaged =
              modeController.isSameOriginWeb ||
              modeController.hasOfficialAutoServer;
          return HomeLayout(
            isDemo: false,
            mode: modeController.mode,
            onModeChanged: (target) =>
                _handleModeSelected(context, modeController, target),
            serverConnected: false,
            serverHost: modeController.serverAddress?.host,
            isSwitchingMode: modeController.isSwitching,
            refresh: refresh,
            connectView: ConnectServerView(
              prober: prober,
              initialAddress: modeController.serverAddress,
              initialError: modeController.connectionError,
              sameOriginMode: autoManaged,
              sameOriginUri: modeController.isSameOriginWeb
                  ? modeController.sameOriginUri
                  : modeController.serverAddress,
              onConnected: modeController.connectServer,
              onBackToDemo: () => modeController.switchMode(AppMode.demo),
            ),
          );
        }

        return BlocProvider(
          create: (_) => HomeCubit(
            getIt(),
            preferences: getIt.isRegistered<AppPreferences>()
                ? getIt<AppPreferences>()
                : null,
            mode: modeController.mode,
          )..load(),
          child: BlocListener<HomeCubit, HomeState>(
            // The splash stays up until Home has something to show.
            listenWhen: (previous, current) => current is! HomeLoading,
            listener: (context, _) => AppReadyScope.read(context).markReady(),
            child: HomeLayout(
              isDemo: isDemo,
              mode: modeController.mode,
              onModeChanged: (target) =>
                  _handleModeSelected(context, modeController, target),
              serverConnected: modeController.isServerConnected,
              serverHost: modeController.serverAddress?.host,
              isSwitchingMode: modeController.isSwitching,
              autoplayShowcase: autoplayShowcase,
              refresh: refresh,
            ),
          ),
        );
      },
    );
  }
}
