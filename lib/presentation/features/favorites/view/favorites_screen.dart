import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/settings/app_settings_controller.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../domain/models/favorite_entry.dart';
import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/ambient/screen_light.dart';
import '../../../widgets/feedback/status_views.dart';
import '../../../widgets/movie_poster_card.dart';
import '../../../widgets/navigation/dock_fade.dart';

/// Saved favorite films for the active mode (Demo or Cinema).
class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key, this.settingsController});

  final AppSettingsController? settingsController;

  @override
  Widget build(BuildContext context) {
    final controller =
        settingsController ??
        (getIt.isRegistered<AppSettingsController>()
            ? getIt<AppSettingsController>()
            : null);

    if (controller == null) {
      return const _FavoritesView(entries: []);
    }

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => _FavoritesView(entries: controller.favorites),
    );
  }
}

class _FavoritesView extends StatelessWidget {
  const _FavoritesView({required this.entries});

  final List<FavoriteEntry> entries;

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
                          child: _Title(title: l10n.favoritesTitle, count: 0),
                        ),
                        Expanded(
                          child: EmptyStateView(
                            icon: Icons.favorite_outline,
                            title: l10n.favoritesEmptyTitle,
                            description: l10n.favoritesEmptyBody,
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _Title(
                            title: l10n.favoritesTitle,
                            count: entries.length,
                          ),
                          const SizedBox(height: AppSpacing.xxl),
                          Wrap(
                            spacing: layout.posterGap,
                            runSpacing: AppSpacing.xxl,
                            children: [
                              for (final entry in entries)
                                MoviePosterCard(
                                  movie: entry.movie,
                                  onTap: () => context.push(
                                    AppRoutes.detail(entry.movie.id),
                                  ),
                                ),
                            ],
                          ),
                        ],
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

class _Title extends StatelessWidget {
  const _Title({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    final compact = ResponsiveLayout.of(context).isCompact;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      spacing: AppSpacing.md,
      children: [
        Flexible(
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: compact ? AppTextStyles.screen : AppTextStyles.screenLarge,
            ),
          ),
        ),
        if (count > 0)
          ExcludeSemantics(
            child: Text('$count'.padLeft(2, '0'), style: AppTextStyles.count),
          ),
      ],
    );
  }
}
