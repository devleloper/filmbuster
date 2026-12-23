import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Shows [message] as a floating error [bottomInset] above the bottom edge.
void showErrorSnackBar(
  BuildContext context,
  String message, {
  double bottomInset = AppSpacing.xl,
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
        content: Center(heightFactor: 1, child: _ErrorMessage(message)),
      ),
    );
}

class _ErrorMessage extends StatelessWidget {
  const _ErrorMessage(this.message);

  final String message;

  static const double _iconSize = 20;

  static const double _maxWidth = 480;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: _maxWidth),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surfaceRaised,
        borderRadius: AppRadius.controlAll,
        boxShadow: AppShadows.floating,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.md,
        children: [
          const Icon(
            Icons.error_outline,
            size: _iconSize,
            color: AppColors.error,
          ),
          Flexible(child: Text(message, style: AppTextStyles.meta)),
        ],
      ),
    );
  }
}
