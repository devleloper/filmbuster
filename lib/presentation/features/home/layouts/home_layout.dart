import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/responsive.dart';
import '../../../../domain/models/app_mode.dart';
import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/ambient/screen_light.dart';
import '../../../widgets/app_buttons.dart';
import '../../../widgets/app_mode_switch.dart';
import '../../../widgets/feedback/status_views.dart';
import '../../../widgets/navigation/dock_fade.dart';
import '../bloc/home_cubit.dart';
import '../widgets/home_actions.dart';
import '../widgets/home_content.dart';
import '../widgets/home_header.dart';

enum HomeRefresh {
  /// The button in the header, plus pulling the page down.
  pull,

  /// Only the button in the header.
  button,
}

class HomeLayout extends StatefulWidget {
  const HomeLayout({
    super.key,
    required this.refresh,
    this.isDemo = false,
    this.mode,
    this.onModeChanged,
    this.serverConnected = true,
    this.serverHost,
    this.onServerTap,
    this.isSwitchingMode = false,
    this.connectView,
  });

  final HomeRefresh refresh;

  /// Names the rails after the bundled catalogue when in Demo mode.
  final bool isDemo;

  /// Active runtime mode shown in the header switch; defaults from [isDemo].
  final AppMode? mode;
  final ValueChanged<AppMode>? onModeChanged;
  final bool serverConnected;
  final String? serverHost;
  final VoidCallback? onServerTap;
  final bool isSwitchingMode;

  /// Replaces the catalogue when Cinema mode still needs a server connection.
  final Widget? connectView;

  @override
  State<HomeLayout> createState() => _HomeLayoutState();
}

class _HomeLayoutState extends State<HomeLayout> {
  /// Carries the header, with the focus on its buttons, between the showcase
  /// and the top of the other states.
  final _headerKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final connectView = widget.connectView;
    final compact = ResponsiveLayout.of(context).isCompact;
    final onRefresh = connectView == null
        ? context.read<HomeCubit>().load
        : null;
    final header = HomeHeader(
      key: _headerKey,
      modeSwitch: AppModeSwitch(
        mode: widget.mode ?? (widget.isDemo ? AppMode.demo : AppMode.cinema),
        onChanged: widget.onModeChanged ?? (_) {},
        serverConnected: widget.serverConnected,
        serverHost: widget.serverHost,
        onServerTap: widget.onServerTap,
        isSwitching: widget.isSwitchingMode,
      ),
      onRefresh: onRefresh,
    );

    return Scaffold(
      backgroundColor: AppColors.transparent,
      body: ColoredBox(
        color: AppColors.background,
        child: Stack(
          children: [
            Positioned.fill(
              child: connectView != null
                  ? _PinnedHeader(header: header, child: connectView)
                  : BlocBuilder<HomeCubit, HomeState>(
                      builder: (context, state) => switch (state) {
                        HomeLoading() => _PinnedHeader(
                          header: header,
                          child: const LoadingStateView(),
                        ),
                        HomeFailure(:final failure) => _PinnedHeader(
                          header: header,
                          child: ErrorStateView(
                            message: context.l10n.failure(failure),
                            onRetry: context.read<HomeCubit>().load,
                          ),
                        ),
                        HomeEmpty() => _PinnedHeader(
                          header: header,
                          child: const _EmptyCatalogue(),
                        ),
                        HomeSuccess() => HomeContent(
                          state: state,
                          isDemo: widget.isDemo,
                          header: header,
                          pullToRefresh: widget.refresh == HomeRefresh.pull,
                        ),
                      },
                    ),
            ),
            if (compact) ...[
              const Positioned(left: 0, right: 0, bottom: 0, child: DockFade()),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: HomeActions.dock(onRefresh: onRefresh),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The header above a state that fills the rest of the screen.
class _PinnedHeader extends StatelessWidget {
  const _PinnedHeader({required this.header, required this.child});

  final Widget header;
  final Widget child;

  @override
  Widget build(BuildContext context) => ScreenLight(
    child: Column(
      children: [
        header,
        Expanded(child: child),
      ],
    ),
  );
}

class _EmptyCatalogue extends StatelessWidget {
  const _EmptyCatalogue();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return EmptyStateView(
      icon: Icons.movie_filter_outlined,
      title: l10n.homeEmptyTitle,
      description: l10n.homeEmptyBody,
      primary: PrimaryButton(
        onPressed: context.read<HomeCubit>().load,
        child: Text(l10n.homeRefresh),
      ),
    );
  }
}
