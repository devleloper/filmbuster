import 'package:flutter/material.dart' show Scaffold;
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/router/back_navigation.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/ambient/ambient_light.dart';
import '../../../widgets/ambient/screen_light.dart';
import '../../../widgets/app_header.dart';
import '../../../widgets/feedback/status_views.dart';
import '../../../widgets/film_list.dart';
import '../bloc/person_cubit.dart';
import '../widgets/person_hero.dart';
import '../widgets/person_shimmer.dart';

class PersonLayout extends StatelessWidget {
  const PersonLayout({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: _PersonLight(
        child: Column(
          children: [
            AppHeader(
              onBack: context.popOrGoHome,
              title: context.l10n.detailCrewTitle,
            ),
            Expanded(
              child: BlocBuilder<PersonCubit, PersonState>(
                builder: (context, state) => switch (state) {
                  PersonLoading() => const PersonShimmer(),
                  PersonFailure(:final failure) => ErrorStateView(
                    message: context.l10n.failure(failure),
                    onRetry: context.read<PersonCubit>().load,
                    onBack: context.popOrGoHome,
                  ),
                  PersonSuccess() => _PersonBody(state: state),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Adds the colour of the person's first film to the light of the page.
class _PersonLight extends StatelessWidget {
  const _PersonLight({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final layout = ResponsiveLayout.of(context);
    final poster = context.select(
      (PersonCubit cubit) => switch (cubit.state) {
        PersonSuccess(:final movies) => movies.firstOrNull?.posterPath,
        _ => null,
      },
    );
    return ScreenLight(
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          if (poster != null)
            Positioned(
              left: -80,
              top: -100,
              width: layout.size.width * 0.9,
              height: layout.isCompact ? 410 : 530,
              child: AmbientLight(picture: poster, opacity: 0.43, blur: 115),
            ),
          child,
        ],
      ),
    );
  }
}

class _PersonBody extends StatelessWidget {
  const _PersonBody({required this.state});

  final PersonSuccess state;

  @override
  Widget build(BuildContext context) {
    final layout = ResponsiveLayout.of(context);
    final compact = layout.isCompact;
    final l10n = context.l10n;
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: layout.pageMargins + EdgeInsets.only(top: compact ? 64 : 77),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PersonHero(
                  person: state.person,
                  filmPoster: state.movies.firstOrNull?.posterPath,
                ),
                const SizedBox(height: 46),
                Semantics(
                  header: true,
                  child: Text(
                    l10n.personFilmography,
                    style: compact
                        ? AppTextStyles.subsection
                        : AppTextStyles.section,
                  ),
                ),
                SizedBox(height: compact ? AppSpacing.xl : AppSpacing.lg),
                if (state.movies.isEmpty)
                  Text(l10n.personNoFilms, style: AppTextStyles.note),
              ],
            ),
          ),
        ),
        FilmList(
          movies: state.movies,
          onOpen: (movie) => context.push(AppRoutes.detail(movie.id)),
        ),
        SliverPadding(
          padding: EdgeInsets.only(
            bottom: AppSpacing.xxxl + MediaQuery.paddingOf(context).bottom,
          ),
        ),
      ],
    );
  }
}
