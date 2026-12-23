import 'package:flutter/widgets.dart';

import '../../theme/app_theme.dart';

/// Darkens the end of a page behind the floating navigation bar, whose space
/// the page sees as bottom padding.
class DockFade extends StatelessWidget {
  const DockFade({super.key});

  static const double _reach = 42;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: SizedBox(
      height: MediaQuery.paddingOf(context).bottom + _reach,
      child: DecoratedBox(
        decoration: BoxDecoration(gradient: AppGradients.dock),
      ),
    ),
  );
}
