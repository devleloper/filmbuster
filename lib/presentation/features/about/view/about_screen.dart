import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/mode/app_mode_controller.dart';
import '../../../../domain/models/app_mode.dart';
import '../../../../domain/repositories/cinema_repository.dart';
import '../../../../l10n/l10n.dart';
import '../../../widgets/cinema/connect_server_view.dart';
import '../../../widgets/glass_sheet.dart';
import '../bloc/about_cubit.dart';
import '../layouts/about_layout.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  Future<void> _openChangeServer(
    BuildContext context,
    AppModeController controller,
    ServerProber prober,
  ) async {
    await showGlassModal<void>(
      context: context,
      title: context.l10n.aboutServerTitle,
      builder: (modalContext) => ConnectServerView(
        prober: prober,
        initialAddress: controller.serverAddress,
        initialError: controller.connectionError,
        sameOriginMode: controller.isSameOriginWeb,
        sameOriginUri: controller.sameOriginUri,
        showBackToDemo: false,
        inSheet: true,
        onConnected: (uri, capabilities) {
          Navigator.of(modalContext).pop();
          controller.connectServer(uri, capabilities);
        },
        onBackToDemo: () {
          Navigator.of(modalContext).pop();
          controller.switchMode(AppMode.demo);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final modeController = getIt.isRegistered<AppModeController>()
        ? getIt<AppModeController>()
        : null;
    final prober = getIt.isRegistered<ServerProber>()
        ? getIt<ServerProber>()
        : null;

    if (modeController == null) {
      return BlocProvider(
        create: (_) => AboutCubit(getIt())..load(),
        child: const AboutLayout(),
      );
    }

    return BlocProvider(
      create: (_) => AboutCubit(getIt())..load(),
      child: ListenableBuilder(
        listenable: modeController,
        builder: (context, _) {
          final isCinema = modeController.mode == AppMode.cinema;
          final serverInfo = isCinema
              ? AboutServerInfo(
                  address: modeController.serverAddress,
                  isConnected: modeController.isServerConnected,
                  featuresSummary: switch (modeController.capabilities) {
                    final capabilities? => context.l10n.serverFeatures(
                      capabilities,
                    ),
                    null => null,
                  },
                  canChangeServer:
                      !modeController.isSameOriginWeb && prober != null,
                  onChangeServer: prober == null
                      ? null
                      : () =>
                            _openChangeServer(context, modeController, prober),
                )
              : null;

          return AboutLayout(serverInfo: serverInfo);
        },
      ),
    );
  }
}
