import 'dart:math' as math;

import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

import '../../../../../core/utils/tmdb_genres.dart';
import '../../../../../domain/models/tmdb_movie.dart';
import '../../../../../l10n/l10n.dart';
import '../../../../theme/app_theme.dart';
import '../../../../widgets/app_logo.dart';
import '../../../../widgets/media_image.dart';
import '../../../../widgets/meta_line.dart';
import 'player_button.dart';
import 'player_stage.dart';

/// The way back and what is playing, along the top edge.
class PlayerTopControls extends StatelessWidget {
  const PlayerTopControls({
    super.key,
    required this.title,
    required this.onBack,
    this.movie,
    this.onEnterVr,
  });

  final String? title;
  final VoidCallback onBack;

  /// Gives the year, the genre and the poster, where there is room for them.
  final TmdbMovie? movie;

  /// Null where the VR cinema is not available.
  final VoidCallback? onEnterVr;

  static double _topOf(PlayerStage stage, double safeTop) {
    final Rect(:top, :width, :height) = stage.videoFrame;
    return switch (stage.arrangement) {
      PlayerArrangement.portrait => math.max(
        safeTop,
        math.min(42, top - _Poster.size.height),
      ),
      PlayerArrangement.landscape => math.max(safeTop, AppSpacing.md),
      // Follows the top edge of a letterboxed 16:9 frame while always clearing
      // macOS window buttons / top safe area cleanly.
      PlayerArrangement.wide =>
        safeTop > 0
            ? math.max(
                safeTop + 8,
                ((height - width * 9 / 16) / 2).clamp(0, 45) + 9,
              )
            : ((height - width * 9 / 16) / 2).clamp(0, 45) + 9,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final stage = PlayerStage.of(context);
    final padding = MediaQuery.paddingOf(context);
    final (left, right, height, gap) = switch (stage.arrangement) {
      PlayerArrangement.portrait => (18.0, 22.0, 60.0, 16.0),
      PlayerArrangement.landscape => (44.0, 44.0, 48.0, 10.0),
      PlayerArrangement.wide => (
        padding.top > 0 ? 20.0 : 36.0,
        51.0,
        54.0,
        16.0,
      ),
    };
    final onEnterVr = this.onEnterVr;
    final poster = movie?.posterPath;

    return Padding(
      padding: EdgeInsets.only(
        top: _topOf(stage, padding.top),
        left: math.max(left, padding.left),
        right: math.max(right, padding.right),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: height),
        child: Row(
          spacing: gap,
          children: [
            PlayerButton.glass(
              control: PlayerControl.back,
              icon: Icons.arrow_back,
              label: l10n.actionBack,
              onPressed: onBack,
            ),
            Expanded(
              child: _FilmName(
                title: title ?? '',
                facts: _facts(l10n),
                arrangement: stage.arrangement,
              ),
            ),
            if (onEnterVr != null)
              PlayerButton.glass(
                control: PlayerControl.enterVr,
                icon: Icons.view_in_ar,
                label: l10n.playerVrLabel,
                onPressed: onEnterVr,
              ),
            if (stage.isPortrait && poster != null) _Poster(path: poster),
            if (stage.arrangement == PlayerArrangement.wide) const _Logo(),
          ],
        ),
      ),
    );
  }

  List<String> _facts(AppLocalizations l10n) {
    final movie = this.movie;
    if (movie == null) return const [];
    final genre = [
      ...movie.genres,
      ...genreIdsToNames(movie.genreIds),
    ].firstOrNull;
    return [
      if (movie.releaseYear case final year?) '$year',
      if (genre != null) l10n.genre(genre),
    ];
  }
}

/// The title with the year and the genre below; a phone on its side has room
/// for the title only.
class _FilmName extends StatelessWidget {
  const _FilmName({
    required this.title,
    required this.facts,
    required this.arrangement,
  });

  final String title;
  final List<String> facts;
  final PlayerArrangement arrangement;

  @override
  Widget build(BuildContext context) {
    final isWide = arrangement == PlayerArrangement.wide;
    final showsFacts =
        facts.isNotEmpty && arrangement != PlayerArrangement.landscape;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: isWide ? 3 : AppSpacing.xxs,
      children: [
        Text(
          title,
          style: switch (arrangement) {
            PlayerArrangement.portrait => AppTextStyles.playerTitle,
            PlayerArrangement.landscape => AppTextStyles.subsection,
            PlayerArrangement.wide => AppTextStyles.playerTitleLarge,
          },
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        if (showsFacts)
          Padding(
            padding: EdgeInsets.only(bottom: isWide ? 0 : AppSpacing.xs),
            child: MetaLine(
              facts,
              style: isWide
                  ? AppTextStyles.playerFactsLarge
                  : AppTextStyles.playerFacts,
              maxLines: 1,
            ),
          ),
      ],
    );
  }
}

class _Poster extends StatelessWidget {
  const _Poster({required this.path});

  static const Size size = Size(40, 60);

  final String path;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.borderStrong),
        borderRadius: AppRadius.smAll,
      ),
      child: ClipRRect(
        borderRadius: AppRadius.smAll,
        child: MediaImage(path: path, width: size.width, height: size.height),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();

  static const double _opacity = 0.87;

  @override
  Widget build(BuildContext context) => const Padding(
    // Lines the letters up with the title rather than with the whole row.
    padding: EdgeInsets.only(bottom: 5),
    child: Opacity(opacity: _opacity, child: AppLogo(width: 145, height: 27)),
  );
}
