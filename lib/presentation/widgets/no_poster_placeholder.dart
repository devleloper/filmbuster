import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

import '../../l10n/l10n.dart';
import '../theme/app_theme.dart';

/// Stands in for a poster that is missing or failed to load.
class NoPosterPlaceholder extends StatelessWidget {
  const NoPosterPlaceholder({
    super.key,
    required this.width,
    required this.height,
    this.title,
  });

  final double width;
  final double height;

  /// Film the poster belongs to, for places that do not name it nearby.
  final String? title;

  static const double _iconSize = 32;
  static const int _maxLines = 4;

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    final style = title == null
        ? AppTextStyles.caption
        : AppTextStyles.captionStrong;
    final lineHeight =
        MediaQuery.textScalerOf(context).scale(style.fontSize!) * style.height!;
    return Container(
      width: width,
      height: height,
      color: AppColors.surfaceRaised,
      padding: const EdgeInsets.all(AppSpacing.sm),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.xs,
        children: [
          const Icon(
            Icons.movie_outlined,
            size: _iconSize,
            color: AppColors.textSecondary,
          ),
          Flexible(
            child: LayoutBuilder(
              builder: (context, constraints) => Text(
                title ?? context.l10n.commonNoPoster,
                style: style,
                textAlign: TextAlign.center,
                maxLines: (constraints.maxHeight / lineHeight).floor().clamp(
                  1,
                  _maxLines,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
