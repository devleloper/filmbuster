import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

import '../../core/utils/responsive.dart';
import '../../l10n/l10n.dart';
import '../theme/app_theme.dart';
import 'app_icon_button.dart';

/// Screen header: a frosted back button and a one-line title.
class AppHeader extends StatelessWidget {
  const AppHeader({super.key, required this.onBack, this.title});

  final VoidCallback onBack;
  final String? title;

  /// How far the button's padding reaches past the content margin, so its
  /// arrow lines up with the text below.
  static const double _optical = 12;
  static const double _gap = 10;

  @override
  Widget build(BuildContext context) {
    final layout = ResponsiveLayout.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        layout.leadingMargin - _optical,
        layout.backButtonTop,
        layout.trailingMargin,
        layout.isExpanded ? 30 : 18,
      ),
      child: Row(
        spacing: _gap,
        children: [
          AppIconButton.glass(
            icon: Icons.arrow_back,
            onPressed: onBack,
            semanticLabel: context.l10n.actionBack,
          ),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title ?? '',
                style: layout.isExpanded
                    ? AppTextStyles.section
                    : AppTextStyles.subsection,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
