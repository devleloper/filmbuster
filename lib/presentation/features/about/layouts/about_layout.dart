import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/logging/app_logger.dart';
import '../../../../core/router/back_navigation.dart';
import '../../../../core/utils/external_url.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../domain/models/open_movie.dart';
import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/ambient/screen_light.dart';
import '../../../widgets/app_header.dart';
import '../../../widgets/attribution/app_license_page.dart';
import '../../../widgets/attribution/attribution_section.dart';
import '../../../widgets/attribution/tmdb_attribution.dart';
import '../../../widgets/feedback/status_views.dart';
import '../../../widgets/text_link.dart';
import '../bloc/about_cubit.dart';
import '../widgets/about_banner.dart';
import '../widgets/app_log_export.dart';
import '../widgets/app_version.dart';
import '../widgets/open_movie_credit.dart';
import '../widgets/poster_collage.dart';

/// Server status details rendered in About when the app is in Cinema mode.
class AboutServerInfo {
  const AboutServerInfo({
    required this.address,
    required this.isConnected,
    this.featuresSummary,
    this.canChangeServer = false,
    this.onChangeServer,
  });

  final Uri? address;
  final bool isConnected;
  final String? featuresSummary;
  final bool canChangeServer;
  final VoidCallback? onChangeServer;
}

class AboutLayout extends StatelessWidget {
  const AboutLayout({super.key, this.serverInfo});

  final AboutServerInfo? serverInfo;

  static const double _collageGap = 42;
  static const double _collageTop = 72;

  @override
  Widget build(BuildContext context) {
    final layout = ResponsiveLayout.of(context);
    final movies = _newestFirst(context.watch<AboutCubit>().state);

    final documentEnd =
        layout.leadingMargin +
        math.min(
          ResponsiveLayout.maxDocumentWidth,
          layout.size.width - layout.pageMargins.horizontal,
        );
    final collageStart = documentEnd + _collageGap;
    final collageFits =
        collageStart + PosterCollage.width + layout.trailingMargin <=
        layout.size.width;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: ScreenLight(
        child: Column(
          children: [
            AppHeader(
              title: context.l10n.aboutTitle,
              onBack: context.popOrGoHome,
            ),
            Expanded(
              child: Stack(
                children: [
                  _Document(
                    margins: EdgeInsets.only(
                      left: layout.leadingMargin,
                      right: layout.size.width - documentEnd,
                    ),
                    bannerStill: movies.firstOrNull?.stillPath,
                    serverInfo: serverInfo,
                  ),
                  if (collageFits)
                    Positioned(
                      left: collageStart,
                      top: _collageTop,
                      child: PosterCollage(
                        posterPaths: [
                          for (final movie in movies) ?movie.posterPath,
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static List<OpenMovie> _newestFirst(AboutState state) => switch (state) {
    AboutSuccess(:final movies) => [
      ...movies,
    ]..sort((a, b) => b.year.compareTo(a.year)),
    AboutLoading() || AboutFailure() => const [],
  };
}

class _Document extends StatelessWidget {
  const _Document({
    required this.margins,
    required this.bannerStill,
    required this.serverInfo,
  });

  final EdgeInsets margins;
  final String? bannerStill;
  final AboutServerInfo? serverInfo;

  static const String _appName = 'Filmbuster';
  static final Uri _tmdbHome = Uri.https('www.themoviedb.org', '/');

  static const double _tmdbLogoHeight = 16.2;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sections = [
      if (serverInfo case final info?) _ServerSection(info: info),
      AttributionSection(
        title: l10n.aboutDataSourceTitle,
        children: [
          TmdbAttribution(
            logoHeight: _tmdbLogoHeight,
            link: TextLink(
              label: 'themoviedb.org',
              onTap: ExternalUrl.onTapFor(_tmdbHome),
              semanticLabel: l10n.aboutTmdbLink,
              semanticHint: ExternalUrl.semanticHint,
            ),
          ),
        ],
      ),
      const _OpenMoviesSection(),
      AttributionSection(
        title: l10n.aboutLicensesTitle,
        children: [
          TextLink(
            label: l10n.aboutOpenSourceLicenses,
            icon: Icons.chevron_right_rounded,
            onTap: () => showAppLicensePage(context, applicationName: _appName),
          ),
        ],
      ),
      AttributionSection(
        title: l10n.aboutDiagnosticsTitle,
        description: l10n.aboutDiagnosticsBody,
        children: [
          const AppVersion(),
          AppLogExport(log: AppLogger.recent),
        ],
      ),
    ];

    return ListView(
      padding: margins.copyWith(
        top: AppSpacing.md,
        bottom: AppSpacing.xxxl + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        AboutBanner(stillPath: bannerStill),
        for (final section in sections) ...[
          const SizedBox(height: AttributionSection.gap),
          section,
        ],
      ],
    );
  }
}

class _ServerSection extends StatelessWidget {
  const _ServerSection({required this.info});

  final AboutServerInfo info;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final statusLine = info.isConnected
        ? info.featuresSummary != null
              ? l10n.aboutServerConnectedWithFeatures(info.featuresSummary!)
              : l10n.aboutServerConnected
        : l10n.aboutServerNotConnected;

    return AttributionSection(
      title: l10n.aboutServerTitle,
      description: info.address?.toString() ?? l10n.aboutServerNoAddress,
      children: [
        Text(statusLine, style: AppTextStyles.note),
        if (info.canChangeServer && info.onChangeServer != null)
          TextLink(
            label: l10n.aboutServerChange,
            icon: Icons.chevron_right_rounded,
            onTap: info.onChangeServer,
          ),
      ],
    );
  }
}

class _OpenMoviesSection extends StatelessWidget {
  const _OpenMoviesSection();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AboutCubit>().state;
    return AttributionSection(
      title: context.l10n.aboutOpenMoviesTitle,
      titleStyle: AppTextStyles.section,
      description: context.l10n.aboutOpenMoviesBody,
      children: switch (state) {
        AboutLoading() => const [LoadingStateView()],
        AboutFailure(:final failure) => [
          ErrorStateView(
            message: context.l10n.failure(failure),
            onRetry: context.read<AboutCubit>().load,
          ),
        ],
        AboutSuccess(:final movies) => [
          for (final movie in movies) OpenMovieCredit(movie: movie),
        ],
      },
    );
  }
}
