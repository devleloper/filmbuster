import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

import '../../../l10n/l10n.dart';

/// The tabs of the app shell, in the order of the shell's branches.
enum AppTab {
  home(Icons.home_outlined, Icons.home),
  search(Icons.search, Icons.search),
  favorites(Icons.favorite_outline, Icons.favorite),
  history(Icons.history, Icons.history),
  settings(Icons.settings_outlined, Icons.settings);

  const AppTab(this.icon, this.activeIcon);

  /// Default tabs rendered by the navigation shell.
  static const List<AppTab> defaultTabs = [
    AppTab.home,
    AppTab.search,
    AppTab.favorites,
    AppTab.history,
    AppTab.settings,
  ];

  final IconData icon;
  final IconData activeIcon;

  String localizedLabel(BuildContext context) => switch (this) {
    AppTab.home => context.l10n.tabHome,
    AppTab.search => context.l10n.tabSearch,
    AppTab.favorites => context.l10n.tabFavorites,
    AppTab.history => context.l10n.tabHistory,
    AppTab.settings => context.l10n.tabSettings,
  };
}
