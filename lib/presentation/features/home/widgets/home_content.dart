import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../domain/models/tmdb_movie.dart';
import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/movie_poster_reel.dart';
import '../bloc/home_cubit.dart';
import 'film_showcase.dart';

/// The loaded Home page: header, showcase and shelves scroll as one while the
/// showcase backdrop stays pinned to the top edge during pull-down overscroll.
class HomeContent extends StatefulWidget {
  const HomeContent({
    super.key,
    required this.state,
    required this.isDemo,
    required this.header,
    required this.pullToRefresh,
    this.autoplayShowcase = true,
  });

  final HomeSuccess state;

  /// The bundled catalogue is one shelf; TMDB has charts.
  final bool isDemo;
  final Widget header;
  final bool pullToRefresh;
  final bool autoplayShowcase;

  @override
  State<HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<HomeContent> {
  static const double _shelfGap = 28;
  final ValueNotifier<double> _overscroll = ValueNotifier(0);

  @override
  void dispose() {
    _overscroll.dispose();
    super.dispose();
  }

  bool _onScrollNotification(ScrollNotification notification) {
    if (notification.depth != 0) return false;
    final pixels = notification.metrics.pixels;
    final pull = pixels < 0 ? -pixels : 0.0;
    if ((_overscroll.value - pull).abs() >= 0.5 ||
        (pull == 0 && _overscroll.value != 0)) {
      _overscroll.value = pull;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final layout = ResponsiveLayout.of(context);
    final l10n = context.l10n;
    final state = widget.state;
    void open(TmdbMovie movie) => context.push(AppRoutes.detail(movie.id));

    final shelves = [
      if (widget.isDemo)
        (l10n.homeOpenMovies, state.popular)
      else ...[
        (l10n.homePopular, state.popular),
        (l10n.homeTopRated, state.topRated),
        (l10n.homeTrending, state.trending),
      ],
    ].where((shelf) => shelf.$2.isNotEmpty);

    final bottomGap = layout.isCompact ? 34.0 : _shelfGap;
    final page = NotificationListener<ScrollNotification>(
      onNotification: _onScrollNotification,
      child: ListView(
        key: const PageStorageKey('home'),
        scrollCacheExtent: const ScrollCacheExtent.pixels(300),
        addRepaintBoundaries: true,
        // Lets a short page be pulled down too.
        physics: widget.pullToRefresh
            ? const AlwaysScrollableScrollPhysics()
            : null,
        padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
        children: [
          if (state.trending.isEmpty)
            widget.header
          else
            RepaintBoundary(
              child: FilmShowcase(
                movies: state.trending,
                header: widget.header,
                onMovieTap: open,
                autoplay: widget.autoplayShowcase,
                overscroll: _overscroll,
              ),
            ),
          SizedBox(height: layout.isCompact ? 30 : 15),
          if (state.continueWatching.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(bottom: bottomGap),
              child: RepaintBoundary(
                child: MoviePosterReel(
                  title: l10n.homeContinueWatching,
                  movies: state.continueWatching,
                  leadingMargin: layout.stillMargin,
                  progressOf: (movie) => state.watchProgress[movie.id],
                  onMovieTap: open,
                ),
              ),
            ),
          for (final (title, movies) in shelves)
            Padding(
              padding: EdgeInsets.only(bottom: bottomGap),
              child: RepaintBoundary(
                child: MoviePosterReel(
                  title: title,
                  movies: movies,
                  leadingMargin: layout.stillMargin,
                  onMovieTap: open,
                ),
              ),
            ),
        ],
      ),
    );
    if (!widget.pullToRefresh) return page;

    return RefreshIndicator(
      onRefresh: context.read<HomeCubit>().refresh,
      color: AppColors.textPrimary,
      backgroundColor: AppColors.surfaceRaised,
      child: page,
    );
  }
}
