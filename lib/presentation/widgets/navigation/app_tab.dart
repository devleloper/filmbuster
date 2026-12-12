import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

import '../../../l10n/l10n.dart';

/// The tabs of the app shell, in the order of the shell's branches.
enum AppTab {
  home('Home', Icons.home),
  search('Search', Icons.search);

  const AppTab(this.label, this.icon);

  /// Default tabs rendered by the navigation shell.
  static const List<AppTab> defaultTabs = [AppTab.home, AppTab.search];

  final String label;
  final IconData icon;

  String localizedLabel(BuildContext context) => switch (this) {
    AppTab.home => context.l10n.tabHome,
    AppTab.search => context.l10n.tabSearch,
  };
}
