import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';

/// Says what went wrong in the player, with an optional [detail] below.
class PlayerErrorPanel extends StatelessWidget {
  const PlayerErrorPanel(this.message, {super.key, this.detail});

  final String message;
  final String? detail;

  static const double width = 338;
  static const double _minHeight = 56;
  static const double _iconSize = 22;

  @override
  Widget build(BuildContext context) {
    final detail = this.detail;
    return Container(
      width: width,
      constraints: const BoxConstraints(minHeight: _minHeight),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.md,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surfaceRaised,
        borderRadius: AppRadius.cardAll,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: AppSpacing.sm,
        children: [
          const Icon(
            Icons.error_outline,
            size: _iconSize,
            color: AppColors.error,
          ),
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.xxs,
              children: [
                Text(message, style: AppTextStyles.label),
                if (detail != null) Text(detail, style: AppTextStyles.note),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Shows [message] for a few seconds, [bottomInset] above the bottom edge.
void showPlayerError(
  BuildContext context,
  String message, {
  required double bottomInset,
}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.transparent,
        elevation: 0,
        duration: AppDurations.errorMessage,
        padding: EdgeInsets.zero,
        margin: EdgeInsets.fromLTRB(
          AppSpacing.xl,
          0,
          AppSpacing.xl,
          bottomInset,
        ),
        content: Center(heightFactor: 1, child: PlayerErrorPanel(message)),
      ),
    );
}
