import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/mode/app_mode_controller.dart';
import '../../../../domain/models/app_mode.dart';
import '../../../../domain/repositories/app_preferences.dart';
import '../../../../l10n/l10n.dart';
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

    final preferences = getIt.isRegistered<AppPreferences>()
        ? getIt<AppPreferences>()
        : null;

    if (modeController == null) {
      return BlocProvider(
        create: (_) =>
            SearchCubit(getIt(), preferences: preferences)..loadSuggestions(),
        child: const SearchLayout(),
      );
    }

    return ListenableBuilder(
      listenable: modeController,
      builder: (context, _) {
        if (modeController.needsServerSetup) {
          return Scaffold(
            body: EmptyStateView(
              icon: Icons.dns_rounded,
              title: context.l10n.searchNeedsServerTitle,
              description: context.l10n.searchNeedsServerBody,
            ),
          );
        }

        return BlocProvider(
          create: (_) =>
              SearchCubit(getIt(), preferences: preferences)..loadSuggestions(),
          child: SearchLayout(isDemo: modeController.mode == AppMode.demo),
        );
      },
    );
  }
}
