import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../domain/models/tmdb_movie.dart';
import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_buttons.dart';
import '../../../widgets/feedback/shimmer_placeholder.dart';
import '../../../widgets/film_list.dart';
import '../../../widgets/film_row.dart';
import '../../../widgets/movie_poster_reel.dart';
import '../bloc/search_cubit.dart';

/// Films for the submitted query, or why there are none. Before a search it
/// suggests films from the catalogue.
class SearchResults extends StatelessWidget {
  const SearchResults({
    super.key,
    required this.firstResultFocusNode,
    required this.suggestionsTitle,
    required this.onClear,
    this.isDense = false,
  });

  final FocusNode firstResultFocusNode;
  final String suggestionsTitle;
  final VoidCallback onClear;

  /// Saves height while the on-screen keyboard is up.
  final bool isDense;

  static EdgeInsets _paddingOf(BuildContext context, {double top = 42}) =>
      EdgeInsets.only(
        top: top,
        bottom: AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
      );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    void open(TmdbMovie movie) => context.push(AppRoutes.detail(movie.id));
    return BlocBuilder<SearchCubit, SearchState>(
      builder: (context, state) => switch (state) {
        SearchInitial(:final suggestions) => _Suggestions(
          title: suggestionsTitle,
          movies: suggestions,
          onOpen: open,
        ),
        SearchLoading() => const _Loading(),
        SearchFailure(:final failure) => _Message(
          title: l10n.searchUnavailable,
          body: l10n.failure(failure),
          actionLabel: l10n.actionRetry,
          onAction: context.read<SearchCubit>().retry,
        ),
        SearchSuccess(:final results) when results.isEmpty => _Message(
          title: l10n.searchNoResultsTitle,
          body: l10n.searchNoResultsBody,
          actionLabel: l10n.searchReset,
          onAction: onClear,
        ),
        SearchSuccess(:final results) => _Found(
          movies: results,
          firstFocusNode: firstResultFocusNode,
          isDense: isDense,
          onOpen: open,
        ),
      },
    );
  }
}

class _Suggestions extends StatelessWidget {
  const _Suggestions({
    required this.title,
    required this.movies,
    required this.onOpen,
  });

  final String title;
  final List<TmdbMovie> movies;
  final ValueChanged<TmdbMovie> onOpen;

  @override
  Widget build(BuildContext context) {
    final layout = ResponsiveLayout.of(context);
    return SingleChildScrollView(
      padding: SearchResults._paddingOf(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: layout.pageMargins,
            child: Text(
              context.l10n.searchEmptyBody,
              style: AppTextStyles.body.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          SizedBox(height: layout.isCompact ? 38 : 52),
          MoviePosterReel(
            title: title,
            movies: movies,
            showFacts: false,
            onMovieTap: onOpen,
          ),
        ],
      ),
    );
  }
}

class _Found extends StatelessWidget {
  const _Found({
    required this.movies,
    required this.firstFocusNode,
    required this.isDense,
    required this.onOpen,
  });

  final List<TmdbMovie> movies;
  final FocusNode firstFocusNode;
  final bool isDense;
  final ValueChanged<TmdbMovie> onOpen;

  @override
  Widget build(BuildContext context) {
    final layout = ResponsiveLayout.of(context);
    final count = context.l10n.searchResultCount(movies.length);
    return Semantics(
      container: true,
      liveRegion: true,
      label: count,
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: layout.pageMargins.copyWith(
              top: layout.isCompact ? 34 : 44,
              bottom: layout.isCompact ? AppSpacing.lg : 18,
            ),
            sliver: SliverToBoxAdapter(
              child: ExcludeSemantics(
                child: Text(
                  count.toUpperCase().replaceAll(' ', '  '),
                  style: AppTextStyles.eyebrow,
                ),
              ),
            ),
          ),
          FilmList(
            movies: movies,
            firstFocusNode: firstFocusNode,
            isDense: isDense,
            onOpen: onOpen,
          ),
          SliverPadding(padding: SearchResults._paddingOf(context, top: 0)),
        ],
      ),
    );
  }
}

/// Why there are no films, with a way forward.
class _Message extends StatelessWidget {
  const _Message({
    required this.title,
    required this.body,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String body;
  final String actionLabel;
  final VoidCallback onAction;

  static const double _minButtonWidth = 192;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding:
          ResponsiveLayout.of(context).pageMargins +
          SearchResults._paddingOf(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            liveRegion: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.lg,
              children: [
                Text(title, style: AppTextStyles.subsection),
                Text(
                  body,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 56),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: _minButtonWidth),
            child: SecondaryButton(
              onPressed: onAction,
              child: Text(actionLabel),
            ),
          ),
        ],
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  static const int _rowCount = 3;

  @override
  Widget build(BuildContext context) {
    const poster = FilmRow.posterSize;
    return ShimmerGroup(
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding:
            ResponsiveLayout.of(context).pageMargins +
            SearchResults._paddingOf(context),
        itemCount: _rowCount,
        separatorBuilder: (_, _) => AppSpacing.vGapLg,
        itemBuilder: (_, _) => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.xl,
          children: [
            ShimmerBox(width: poster.width, height: poster.height),
            Flexible(
              child: Padding(
                padding: const EdgeInsets.only(top: 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.xl,
                  children: [
                    ShimmerBox(
                      width: 133,
                      height: AppTextStyles.subsection.fontSize,
                    ),
                    ShimmerBox(
                      width: 193,
                      height: AppTextStyles.subsection.fontSize,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
