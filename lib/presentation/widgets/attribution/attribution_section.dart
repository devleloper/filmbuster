import 'package:flutter/widgets.dart';

import '../../theme/app_theme.dart';

/// A titled block of the About screen, such as "Data source" or "Licenses".
///
/// The title is a screen-reader heading, and the D-pad walks through the
/// whole section before it leaves it.
class AttributionSection extends StatelessWidget {
  const AttributionSection({
    super.key,
    required this.title,
    required this.children,
    this.description,
    this.titleStyle = AppTextStyles.subsection,
  });

  /// Vertical distance between the parts of a section and between sections.
  static const double gap = 22;

  final String title;
  final String? description;
  final List<Widget> children;
  final TextStyle titleStyle;

  @override
  Widget build(BuildContext context) {
    return FocusTraversalGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // container: keeps the heading its own node instead of merging
          // the description and links into one "header".
          Semantics(
            container: true,
            header: true,
            child: Text(title, style: titleStyle),
          ),
          if (description case final description?) ...[
            const SizedBox(height: gap),
            Text(
              description,
              style: AppTextStyles.body.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
          for (final child in children) ...[const SizedBox(height: gap), child],
        ],
      ),
    );
  }
}
