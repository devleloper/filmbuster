import 'package:flutter/widgets.dart';

import '../../../../core/utils/responsive.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/feedback/shimmer_placeholder.dart';
import '../../../widgets/film_row.dart';
import 'person_hero.dart';

class PersonShimmer extends StatelessWidget {
  const PersonShimmer({super.key});

  static const int _rowCount = 3;

  @override
  Widget build(BuildContext context) {
    final layout = ResponsiveLayout.of(context);
    final avatarSize = PersonHero.avatarSizeFor(layout);
    const poster = FilmRow.posterSize;

    return ShimmerGroup(
      child: ListView(
        padding:
            layout.pageMargins +
            EdgeInsets.only(top: layout.isCompact ? 64 : 77),
        children: [
          Row(
            spacing: AppSpacing.xl,
            children: [
              ShimmerBox(
                width: avatarSize,
                height: avatarSize,
                radius: avatarSize / 2,
              ),
              ShimmerBox(width: 160, height: AppTextStyles.section.fontSize),
            ],
          ),
          const SizedBox(height: AppSpacing.giant),
          for (var row = 0; row < _rowCount; row++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.lg),
              child: Row(
                spacing: AppSpacing.xl,
                children: [
                  ShimmerBox(width: poster.width, height: poster.height),
                  ShimmerBox(
                    width: 140,
                    height: AppTextStyles.subsection.fontSize,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
