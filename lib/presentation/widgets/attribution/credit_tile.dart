import 'package:flutter/widgets.dart';

import '../../theme/app_theme.dart';
import 'attribution_section.dart';

/// One credit under a rule: a picture, a title, detail lines and links.
///
/// Screen readers read the text as one node; each link is its own focus
/// stop.
class CreditTile extends StatelessWidget {
  const CreditTile({
    super.key,
    required this.title,
    this.picture,
    this.details = const [],
    this.links = const [],
  });

  final String title;

  /// Decoration above the title.
  final Widget? picture;

  /// Lines shown in full, never ellipsized: a CC BY attribution has to be
  /// complete.
  final List<String> details;

  final List<Widget> links;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(top: AttributionSection.gap),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (picture case final picture?) ...[picture, AppSpacing.vGapSm],
          MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpacing.sm,
              children: [
                Text(title, style: AppTextStyles.action),
                for (final line in details)
                  Text(line, style: AppTextStyles.note),
              ],
            ),
          ),
          if (links.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xxs),
              child: Wrap(spacing: AppSpacing.xxxl, children: links),
            ),
        ],
      ),
    );
  }
}
