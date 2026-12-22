import 'package:flutter/widgets.dart';

import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_buttons.dart';
import 'player_error_panel.dart';

/// Says why the film did not start and offers to try again.
class PlaybackErrorView extends StatelessWidget {
  const PlaybackErrorView({
    super.key,
    required this.reason,
    required this.onRetry,
  });

  final String reason;
  final VoidCallback onRetry;

  static const double _minRetryWidth = 188;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.lg,
          children: [
            Semantics(
              liveRegion: true,
              child: PlayerErrorPanel(l10n.playerErrorLoad, detail: reason),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: _minRetryWidth),
              child: PrimaryButton(
                onPressed: onRetry,
                autofocus: true,
                child: Text(l10n.actionRetry),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
