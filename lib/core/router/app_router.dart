import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../presentation/features/about/view/about_screen.dart';
import '../../presentation/features/detail/view/detail_screen.dart';
import '../../presentation/features/favorites/view/favorites_screen.dart';
import '../../presentation/features/history/view/history_screen.dart';
import '../../presentation/features/home/view/home_screen.dart';
import '../../presentation/features/person/view/person_screen.dart';
import '../../presentation/features/player/view/player_screen.dart';
import '../../presentation/features/search/view/search_screen.dart';
import '../../presentation/features/settings/view/settings_screen.dart';
import '../../presentation/screens/main_screen.dart';
import '../../presentation/theme/app_theme.dart';
import '../../presentation/widgets/navigation/animated_shell_content.dart';
import '../../presentation/widgets/navigation/app_tab.dart';
import 'app_routes.dart';
import 'route_args.dart';

GoRouter buildRouter() {
  // Screens outside the tabs name the root navigator as their parent;
  // otherwise go_router pushes them into the current tab's navigator, under
  // the tab bar.
  final rootNavigatorKey = GlobalKey<NavigatorState>();
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: AppRoutes.home,
    routes: [
      StatefulShellRoute(
        builder: (context, state, navigationShell) =>
            MainScreen(navigationShell: navigationShell),
        navigatorContainerBuilder: (context, navigationShell, children) =>
            AnimatedShellContent(
              currentIndex: navigationShell.currentIndex,
              children: children,
            ),
        branches: [
          for (final tab in AppTab.values)
            StatefulShellBranch(routes: [_tabRoute(tab)]),
        ],
      ),
      GoRoute(
        path: AppRoutes.detailPattern,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final id = _idOf(state);
          return DetailScreen(key: ValueKey(id), id: id);
        },
      ),
      GoRoute(
        path: AppRoutes.personPattern,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final id = _idOf(state);
          return PersonScreen(key: ValueKey(id), id: id);
        },
      ),
      GoRoute(
        path: AppRoutes.about,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const AboutScreen(),
      ),
      GoRoute(
        path: AppRoutes.player,
        parentNavigatorKey: rootNavigatorKey,
        redirect: (context, state) =>
            state.extra is PlayerRouteArgs ? null : AppRoutes.home,
        builder: (context, state) => switch (state.extra) {
          final PlayerRouteArgs args => PlayerScreen(args: args),
          _ => const _ClosedPlayer(),
        },
      ),
    ],
  );
}

GoRoute _tabRoute(AppTab tab) => switch (tab) {
  AppTab.home => GoRoute(
    path: AppRoutes.home,
    builder: (context, state) => const HomeScreen(),
  ),
  AppTab.search => GoRoute(
    path: AppRoutes.search,
    builder: (context, state) => const SearchScreen(),
  ),
  AppTab.favorites => GoRoute(
    path: AppRoutes.favorites,
    builder: (context, state) => const FavoritesScreen(),
  ),
  AppTab.history => GoRoute(
    path: AppRoutes.history,
    builder: (context, state) => const HistoryScreen(),
  ),
  AppTab.settings => GoRoute(
    path: AppRoutes.settings,
    builder: (context, state) => const SettingsScreen(),
  ),
};

/// A malformed id becomes 0, which matches no movie or person, so the
/// screen shows its error state.
int _idOf(GoRouterState state) =>
    int.tryParse(state.pathParameters['id'] ?? '') ?? 0;

/// Stands in for a player that the browser's Back button brought back: the
/// history keeps the address but not the film, so this leaves for the page
/// below at once, in the same history entry.
class _ClosedPlayer extends StatefulWidget {
  const _ClosedPlayer();

  @override
  State<_ClosedPlayer> createState() => _ClosedPlayerState();
}

class _ClosedPlayerState extends State<_ClosedPlayer> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Router.neglect(
        context,
        () => context.canPop() ? context.pop() : context.go(AppRoutes.home),
      );
    });
  }

  @override
  Widget build(BuildContext context) =>
      const ColoredBox(color: AppColors.background);
}
