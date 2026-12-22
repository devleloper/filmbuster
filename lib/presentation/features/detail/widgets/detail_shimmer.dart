import 'package:flutter/widgets.dart';

import '../../../../core/utils/responsive.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/feedback/shimmer_placeholder.dart';
import 'film_facts.dart';
import 'film_page_metrics.dart';

/// The film's page before its data arrives, with bars where text will be.
class DetailShimmer extends StatelessWidget {
  const DetailShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    final layout = ResponsiveLayout.of(context);
    final compact = layout.isCompact;
    final poster = FilmFacts.posterSizeFor(layout);
    final bodyBar = AppTextStyles.body.fontSize!;
    return ShimmerGroup(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding:
            layout.filmMargins +
            EdgeInsets.only(top: FilmPageMetrics.of(layout).factsTop),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: ResponsiveLayout.maxTextWidth,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.lg,
            children: [
              Row(
                spacing: AppSpacing.xl,
                children: [
                  ShimmerBox(
                    width: poster.width,
                    height: poster.height,
                    radius: AppRadius.card,
                  ),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: AppSpacing.lg,
                      children: [
                        const ShimmerBox(width: 200, height: 40),
                        ShimmerBox(
                          width: 140,
                          height: AppTextStyles.meta.fontSize,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              ShimmerBox(
                height: 50,
                width: compact ? double.infinity : 184,
                radius: AppRadius.sheet,
              ),
              ShimmerBox(height: bodyBar, width: double.infinity),
              ShimmerBox(height: bodyBar, width: double.infinity),
              ShimmerBox(height: bodyBar, width: 220),
            ],
          ),
        ),
      ),
    );
  }
}
