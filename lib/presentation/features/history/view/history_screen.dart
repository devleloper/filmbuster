import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/settings/app_settings_controller.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../domain/models/watch_history_entry.dart';
import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/ambient/screen_light.dart';
import '../../../widgets/app_buttons.dart';
import '../../../widgets/app_focusable.dart';
import '../../../widgets/app_icon_button.dart';
import '../../../widgets/app_progress_bar.dart';
import '../../../widgets/feedback/status_views.dart';
import '../../../widgets/media_image.dart';
import '../../../widgets/navigation/dock_fade.dart';
import '../../../widgets/no_poster_placeholder.dart';

/// Recently watched films with saved playback progress and quick removal.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key, this.settingsController});

  final AppSettingsController? settingsController;

  @override
  Widget build(BuildContext context) {
    final controller =
        settingsController ??
        (getIt.isRegistered<AppSettingsController>()
            ? getIt<AppSettingsController>()
            : null);

    if (controller == null) {
      return const _HistoryView(entries: [], onRemove: null, onClearAll: null);
    }

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => _HistoryView(
        entries: controller.watchHistory,
        onRemove: controller.removeWatchHistory,
        onClearAll: controller.clearWatchHistory,
      ),
    );
  }
}

class _HistoryView extends StatelessWidget {
  const _HistoryView({
    required this.entries,
    required this.onRemove,
    required this.onClearAll,
  });

  final List<WatchHistoryEntry> entries;
  final ValueChanged<int>? onRemove;
  final VoidCallback? onClearAll;

  @override
  Widget build(BuildContext context) {
    final layout = ResponsiveLayout.of(context);
    final l10n = context.l10n;
    final topPadding = math.max(
      MediaQuery.paddingOf(context).top + AppSpacing.sm,
      layout.isCompact ? 48.0 : 52.0,
    );
    final bottomPadding =
        MediaQuery.paddingOf(context).bottom + AppSpacing.xxxl;

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: ScreenLight(
              child: entries.isEmpty
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding:
                              layout.pageMargins +
                              EdgeInsets.only(top: topPadding),
                          child: _HistoryHeader(
                            title: l10n.historyTitle,
                            count: 0,
                            onClearAll: null,
                          ),
                        ),
                        Expanded(
                          child: EmptyStateView(
                            icon: Icons.history,
                            title: l10n.historyEmptyTitle,
                            description: l10n.historyEmptyBody,
                          ),
                        ),
                      ],
                    )
                  : SingleChildScrollView(
                      padding:
                          layout.pageMargins +
                          EdgeInsets.only(
                            top: topPadding,
                            bottom: bottomPadding,
                          ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: ResponsiveLayout.maxResultsWidth,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _HistoryHeader(
                              title: l10n.historyTitle,
                              count: entries.length,
                              onClearAll: onClearAll,
                            ),
                            const SizedBox(height: AppSpacing.xl),
                            Column(
                              spacing: AppSpacing.md,
                              children: [
                                for (final entry in entries)
                                  _HistoryRow(
                                    entry: entry,
                                    onTap: () => context.push(
                                      AppRoutes.detail(entry.movie.id),
                                    ),
                                    onRemove: onRemove == null
                                        ? null
                                        : () => onRemove!(entry.movie.id),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
          ),
          if (layout.isCompact)
            const Positioned(left: 0, right: 0, bottom: 0, child: DockFade()),
        ],
      ),
    );
  }
}

class _HistoryHeader extends StatelessWidget {
  const _HistoryHeader({
    required this.title,
    required this.count,
    required this.onClearAll,
  });

  final String title;
  final int count;
  final VoidCallback? onClearAll;

  @override
  Widget build(BuildContext context) {
    final compact = ResponsiveLayout.of(context).isCompact;
    final l10n = context.l10n;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.md,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          spacing: AppSpacing.md,
          children: [
            Flexible(
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  style: compact
                      ? AppTextStyles.screen
                      : AppTextStyles.screenLarge,
                ),
              ),
            ),
            if (count > 0)
              ExcludeSemantics(
                child: Text(
                  '$count'.padLeft(2, '0'),
                  style: AppTextStyles.count,
                ),
              ),
          ],
        ),
        if (onClearAll != null)
          SecondaryButton(
            onPressed: onClearAll,
            child: Text(l10n.historyClear),
          ),
      ],
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({
    required this.entry,
    required this.onTap,
    required this.onRemove,
  });

  final WatchHistoryEntry entry;
  final VoidCallback onTap;
  final VoidCallback? onRemove;

  static const Size _posterSize = Size(72, 108);

  static String _formatTime(Duration d) {
    final hours = d.inHours;
    final mins = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final secs = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return hours > 0 ? '$hours:$mins:$secs' : '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final movie = entry.movie;
    final year = movie.releaseYear;
    final timeSummary = entry.durationMs > 0
        ? '${_formatTime(entry.position)} / ${_formatTime(entry.duration)}'
        : _formatTime(entry.position);
    final meta = [if (year != null) '$year', timeSummary].join(' · ');

    return AppFocusable(
      onPressed: onTap,
      semanticLabel: '${movie.title}, $meta',
      borderRadius: AppRadius.cardLargeAll,
      builder: (context, state, child) => Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: state.hovered || state.pressed
              ? AppColors.selectedFill
              : AppColors.surface,
          borderRadius: AppRadius.cardLargeAll,
          border: Border.all(color: AppColors.border),
        ),
        child: child,
      ),
      child: Row(
        spacing: AppSpacing.lg,
        children: [
          ClipRRect(
            borderRadius: AppRadius.controlAll,
            child: MediaImage(
              path: movie.posterPath,
              width: _posterSize.width,
              height: _posterSize.height,
              fallback: NoPosterPlaceholder(
                title: movie.title,
                width: _posterSize.width,
                height: _posterSize.height,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.xs,
              children: [
                Text(
                  movie.title,
                  style: AppTextStyles.posterTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(meta, style: AppTextStyles.caption, maxLines: 1),
                if (entry.durationMs > 0) ...[
                  const SizedBox(height: AppSpacing.xxs),
                  AppProgressBar(value: entry.progress),
                ],
              ],
            ),
          ),
          if (onRemove != null)
            AppIconButton(
              icon: Icons.delete_outline,
              semanticLabel: context.l10n.historyRemove,
              onPressed: onRemove,
            ),
        ],
      ),
    );
  }
}
