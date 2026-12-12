import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/mode/app_mode_controller.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/feedback/status_views.dart';
import '../bloc/search_cubit.dart';
import '../layouts/search_layout.dart';

class SearchScreen extends StatelessWidget {
  const SearchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final modeController = getIt.isRegistered<AppModeController>()
        ? getIt<AppModeController>()
        : null;

    if (modeController == null) {
      return BlocProvider(
        create: (_) => SearchCubit(getIt()),
        child: const SearchLayout(),
      );
    }

    return ListenableBuilder(
      listenable: modeController,
      builder: (context, _) {
        if (modeController.needsServerSetup) {
          return const Scaffold(
            backgroundColor: AppColors.transparent,
            body: DecoratedBox(
              decoration: AppGradients.screenBackgroundDecoration,
              child: EmptyStateView(
                icon: Icons.dns_rounded,
                title: 'Connect your server to search',
                description:
                    'Go to Home to enter the address of your Filmbuster '
                    'server, or switch back to Demo.',
              ),
            ),
          );
        }

        return BlocProvider(
          create: (_) => SearchCubit(getIt()),
          child: const SearchLayout(),
        );
      },
    );
  }
}
