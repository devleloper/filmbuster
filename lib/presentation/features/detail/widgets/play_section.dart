import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

import '../../../../core/utils/device_detector.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_buttons.dart';
import '../bloc/detail_cubit.dart';

/// Watch (or Resume and Start over) and the way to other sources; says so
/// when there is nothing to play and offers a retry when that may help.
class PlaySection extends StatelessWidget {
  const PlaySection({
    super.key,
    required this.title,
    required this.sources,
    required this.onPlay,
    required this.onRetry,
    this.savedPosition,
    this.onResume,
    this.onOtherSources,
  });

  final String title;
  final SourcesStatus sources;
  final VoidCallback onPlay;
  final VoidCallback onRetry;
  final Duration? savedPosition;
  final VoidCallback? onResume;
  final VoidCallback? onOtherSources;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return switch (sources) {
      SourcesLoading() => _Actions(
        children: [
          PrimaryButton(
            onPressed: null,
            loading: true,
            child: Text(l10n.actionPlay),
          ),
        ],
      ),
      SourcesLoaded(first: _?, :final playable) => _Actions(
        children: [
          ..._playButtons(context),
          if (playable.length > 1 && onOtherSources != null)
            SecondaryButton.glass(
              key: const ValueKey(_Action.otherSources),
              onPressed: onOtherSources,
              child: Text(l10n.detailOtherSources),
            ),
        ],
      ),
      SourcesLoaded(canRetry: true) ||
      SourcesFailed() => _Unavailable(onRetry: onRetry),
      SourcesLoaded() => Text(l10n.detailNoSources, style: AppTextStyles.note),
    };
  }

  List<Widget> _playButtons(BuildContext context) {
    final l10n = context.l10n;
    // A remote starts on the button most viewers came for.
    final autofocus =
        DeviceDetector.inputKindOf(context) == InputKind.directional;
    final position = savedPosition;
    if (position == null || onResume == null) {
      return [
        PrimaryButton(
          icon: Icons.play_arrow,
          autofocus: autofocus,
          onPressed: onPlay,
          semanticLabel: '${l10n.actionPlay}, $title',
          child: Text(l10n.actionPlay),
        ),
      ];
    }
    final time = _formatPosition(position);
    return [
      PrimaryButton(
        icon: Icons.play_arrow,
        autofocus: autofocus,
        onPressed: onResume,
        semanticLabel: l10n.detailResumeSemantic(title, time),
        child: Text(l10n.detailResumeFrom(time)),
      ),
      SecondaryButton.glass(
        key: const ValueKey(_Action.startOver),
        onPressed: onPlay,
        semanticLabel: l10n.detailStartOverSemantic(title),
        child: Text(l10n.detailStartOver),
      ),
    ];
  }

  static String _formatPosition(Duration position) {
    final hours = position.inHours;
    final minutes = position.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = position.inSeconds.remainder(60).toString().padLeft(2, '0');
    return hours > 0 ? '$hours:$minutes:$seconds' : '$minutes:$seconds';
  }
}

/// Tells the quiet buttons apart, so that focus stays on its button when
/// another one appears before it.
enum _Action { startOver, otherSources }

/// Full-width buttons in a column on phones, side by side elsewhere.
class _Actions extends StatelessWidget {
  const _Actions({required this.children});

  final List<Widget> children;

  static const double _minWidth = 184;

  @override
  Widget build(BuildContext context) {
    if (ResponsiveLayout.of(context).isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: children,
      );
    }
    return Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.md,
      children: [
        for (final button in children)
          ConstrainedBox(
            key: button.key,
            constraints: const BoxConstraints(minWidth: _minWidth),
            child: button,
          ),
      ],
    );
  }
}

class _Unavailable extends StatelessWidget {
  const _Unavailable({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Wrap(
      spacing: AppSpacing.lg,
      runSpacing: AppSpacing.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(l10n.detailSourcesUnavailable, style: AppTextStyles.note),
        SecondaryButton(
          onPressed: onRetry,
          semanticLabel: l10n.detailRetrySources,
          child: Text(l10n.actionRetry),
        ),
      ],
    );
  }
}
