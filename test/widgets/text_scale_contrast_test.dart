import 'package:filmbuster/domain/models/app_mode.dart';
import 'package:filmbuster/domain/models/content_license.dart';
import 'package:filmbuster/domain/models/tmdb_movie.dart';
import 'package:filmbuster/presentation/theme/app_theme.dart';
import 'package:filmbuster/presentation/widgets/app_buttons.dart';
import 'package:filmbuster/presentation/widgets/app_header.dart';
import 'package:filmbuster/presentation/widgets/app_mode_switch.dart';
import 'package:filmbuster/presentation/widgets/app_progress_bar.dart';
import 'package:filmbuster/presentation/widgets/app_slider.dart';
import 'package:filmbuster/presentation/widgets/app_text_field.dart';
import 'package:filmbuster/presentation/widgets/attribution/attribution_section.dart';
import 'package:filmbuster/presentation/widgets/attribution/credit_tile.dart';
import 'package:filmbuster/presentation/widgets/attribution/license_credit.dart';
import 'package:filmbuster/presentation/widgets/attribution/tmdb_attribution.dart';
import 'package:filmbuster/presentation/widgets/feedback/reconnect_banner.dart';
import 'package:filmbuster/presentation/widgets/feedback/status_views.dart';
import 'package:filmbuster/presentation/widgets/focusable_lift_card.dart';
import 'package:filmbuster/presentation/widgets/glass_sheet.dart';
import 'package:filmbuster/presentation/widgets/movie_poster_card.dart';
import 'package:filmbuster/presentation/widgets/movie_poster_reel.dart';
import 'package:filmbuster/presentation/widgets/navigation/app_tab.dart';
import 'package:filmbuster/presentation/widgets/navigation/glass_nav_bar.dart';
import 'package:filmbuster/presentation/widgets/no_poster_placeholder.dart';
import 'package:filmbuster/presentation/widgets/page_indicator.dart';
import 'package:filmbuster/presentation/widgets/selectable_row.dart';
import 'package:filmbuster/presentation/widgets/text_link.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app.dart';
import '../support/contrast.dart';
import '../support/disk_assets.dart';
import '../support/inter.dart';
import '../support/test_view.dart';

final _movies = [
  for (var i = 1; i <= 3; i++)
    TmdbMovie(
      id: i,
      title: 'An open movie with a long title $i',
      voteAverage: 7.5,
      releaseDate: '2008-04-10',
    ),
];

Widget _sheet({bool firstSelected = true}) => GlassSheet(
  title: 'Subtitles',
  child: ListView(
    padding: GlassSheet.listPadding,
    children: [
      for (final (index, (language, code)) in [
        ('English', 'en'),
        ('French', 'fr'),
        ('German', 'de'),
      ].indexed)
        SelectableRow(
          title: language,
          subtitle: 'Language: $code',
          isSelected: firstSelected && index == 0,
          onTap: () {},
        ),
    ],
  ),
);

Widget _errorView() => ErrorStateView(
  title: 'Something went wrong',
  message: 'Check your connection and try again.',
  onRetry: () {},
  onBack: () {},
);

Widget _offlineView() => ErrorStateView.offline(
  title: "You're offline",
  message: 'Connect this device to a network, then try again.',
  onRetry: () {},
);

Widget _posterCard() => MoviePosterCard(movie: _movies.first, onTap: () {});

Widget _reel({String? title}) =>
    MoviePosterReel(movies: _movies, title: title, onMovieTap: (_) {});

void main() {
  setUpAll(loadInter);

  group('at text scale 2.0 on a 320 dp phone', () {
    final cases = <String, Widget Function()>{
      'GlassSheet with option rows': _sheet,
      'MoviePosterReel': () => _reel(title: 'Open'),
      'ErrorStateView': _errorView,
      'EmptyStateView': () => const EmptyStateView(
        icon: Icons.search_off,
        title: 'No results',
        description: 'Try another title.',
      ),
      'NoPosterPlaceholder': () =>
          const NoPosterPlaceholder(width: 140, height: 200),
      'PrimaryButton': () =>
          PrimaryButton(onPressed: () {}, child: const Text('Go')),
      'GlassNavBar': () => GlassNavBar(currentTab: AppTab.home, onTap: (_) {}),
      'GlassNavBar rail': () =>
          GlassNavBar.rail(currentTab: AppTab.home, onTap: (_) {}),
      'AppHeader with a long title': () => AppHeader(
        title: 'A remarkably long screen title that has to wrap',
        onBack: () {},
      ),
      'AttributionSection': () => SingleChildScrollView(
        child: AttributionSection(
          title: 'Open movies',
          description: 'Films that play in demo mode.',
          children: [TextLink(label: 'Source', onTap: () {})],
        ),
      ),
      'CreditTile': () => SingleChildScrollView(
        child: CreditTile(
          title: 'Big Buck Bunny',
          details: const [
            '(c) copyright 2008, Blender Foundation / www.bigbuckbunny.org',
            'Poster cropped and resized.',
          ],
          links: [
            TextLink(label: 'Source', onTap: () {}),
            TextLink(label: 'License', onTap: () {}),
          ],
        ),
      ),
      'LicenseCredit': () => LicenseCredit(
        license: const ContentLicense(spdxId: 'CC-BY-3.0', name: 'CC BY 3.0'),
        attribution: 'Blender Foundation',
        sourceUrl: Uri.parse('https://peach.blender.org'),
        isModified: true,
      ),
      'TmdbAttribution': () => DefaultAssetBundle(
        bundle: DiskAssetBundle(),
        child: const SingleChildScrollView(
          padding: EdgeInsets.all(AppSpacing.lg),
          child: TmdbAttribution(logoHeight: 12),
        ),
      ),
      'AppModeSwitch': () => AppModeSwitch(
        mode: AppMode.cinema,
        serverConnected: false,
        onChanged: (_) {},
      ),
      'AppTextField with error': () => const Padding(
        padding: EdgeInsets.all(AppSpacing.lg),
        child: AppTextField(
          label: 'Server address',
          hintText: 'https://media.home.arpa',
          errorText: "Enter your server's address.",
        ),
      ),
      'AppProgressBar': () =>
          const SizedBox(width: 240, child: AppProgressBar(value: 0.45)),
      'ReconnectBanner offline': () => ReconnectBanner(
        visible: true,
        mode: ReconnectBannerMode.offline,
        revealDelay: Duration.zero,
        actionLabel: 'Server settings',
        onAction: () {},
      ),
      'ErrorStateView.offline': _offlineView,
    };
    for (final MapEntry(key: name, value: build) in cases.entries) {
      testWidgets('$name lays out without overflow', (tester) async {
        await expectFitsCompactPhoneAtDoubleText(
          tester,
          inApp(Center(child: build())),
        );
      });
    }

    testWidgets('ErrorStateView keeps both buttons on screen', (tester) async {
      await expectFitsCompactPhoneAtDoubleText(
        tester,
        inApp(Center(child: _errorView())),
      );

      expect(find.text('Retry').hitTestable(), findsOneWidget);
      expect(find.text('Go back').hitTestable(), findsOneWidget);
    });

    testWidgets('a poster title is not cut through its glyphs', (tester) async {
      await expectFitsCompactPhoneAtDoubleText(
        tester,
        inApp(Center(child: _reel())),
      );

      final titles = tester.renderObjectList<RenderParagraph>(
        find.text(_movies.first.title),
      );
      expect(titles, hasLength(2));
      for (final title in titles) {
        expect(
          title.size.height,
          greaterThanOrEqualTo(
            title.getMinIntrinsicHeight(title.size.width) - 0.5,
          ),
        );
      }
    });

    testWidgets('a poster reel title grows and the posters keep their size', (
      tester,
    ) async {
      useViewSize(tester, compactPhone);
      Future<(double, Size)> sizesAt(double scale) async {
        useTextScale(tester, scale);
        await tester.pumpWidget(inApp(Center(child: _reel(title: 'Open'))));
        return (
          tester.getSize(find.text('Open')).height,
          tester.getSize(find.byType(FocusableLiftCard).first),
        );
      }

      final (regularTitle, regularPoster) = await sizesAt(1);
      final (largeTitle, largePoster) = await sizesAt(2);
      expect(largeTitle, greaterThan(regularTitle));
      expect(largePoster, regularPoster);
    });
  });

  group('text contrast', () {
    final cases = <String, Widget Function()>{
      'NoPosterPlaceholder': () =>
          const NoPosterPlaceholder(width: 140, height: 200),
      'MoviePosterCard': _posterCard,
      'ErrorStateView': _errorView,
      'GlassSheet with selected and unselected rows': _sheet,
      'PrimaryButton and SecondaryButton': () => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          PrimaryButton(onPressed: () {}, child: const Text('Retry')),
          SecondaryButton(onPressed: () {}, child: const Text('Go back')),
        ],
      ),
      'AppModeSwitch': () =>
          AppModeSwitch(mode: AppMode.demo, onChanged: (_) {}),
      'ErrorStateView.offline': _offlineView,
    };
    for (final MapEntry(key: name, value: build) in cases.entries) {
      testWidgets('$name meets WCAG text contrast', (tester) async {
        useViewSize(tester, compactPhone);
        await tester.pumpWidget(inApp(Center(child: build())));

        await expectLater(tester, meetsGuideline(textContrastGuideline));
      });
    }
  });

  group('tap targets', () {
    final cases = <String, Widget Function()>{
      'PrimaryButton': () =>
          PrimaryButton(onPressed: () {}, child: const Text('Go')),
      'PageIndicator': () =>
          PageIndicator(count: 6, currentIndex: 0, onSelected: (_) {}),
      'GlassNavBar': () => GlassNavBar(currentTab: AppTab.home, onTap: (_) {}),
      'SelectableRow': () => SizedBox(
        width: 320,
        child: SelectableRow(title: 'English', isSelected: true, onTap: () {}),
      ),
      'AppSlider': () => SizedBox(
        width: 300,
        child: AppSlider(
          value: 0.5,
          semanticLabel: 'Volume',
          onChanged: (_) {},
        ),
      ),
      'AppModeSwitch': () =>
          AppModeSwitch(mode: AppMode.demo, onChanged: (_) {}),
    };
    for (final MapEntry(key: name, value: build) in cases.entries) {
      testWidgets('$name meets the Android and iOS minimums', (tester) async {
        await tester.pumpWidget(inApp(Center(child: build())));

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      });
    }

    testWidgets('GlassNavBar labels every tab', (tester) async {
      await tester.pumpWidget(
        inApp(
          Center(
            child: GlassNavBar(currentTab: AppTab.home, onTap: (_) {}),
          ),
        ),
      );

      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    });
  });

  testWidgets('the check mark of a chosen row keeps 3:1 on the sheet', (
    tester,
  ) async {
    await tester.pumpWidget(
      inApp(
        Center(
          child: SelectableRow(title: 'French', isSelected: true, onTap: () {}),
        ),
      ),
    );

    final check = tester.widget<Icon>(find.byIcon(Icons.check));
    final sheet = Color.alphaBlend(AppColors.glass, AppColors.background);
    final row = Color.alphaBlend(AppColors.accentTint, sheet);
    expect(contrastRatio(check.color!, row), greaterThanOrEqualTo(3));
  });

  group('no text below 12 pt', () {
    final cases = <String, Widget Function()>{
      'MoviePosterCard': _posterCard,
      'NoPosterPlaceholder': () =>
          const NoPosterPlaceholder(width: 140, height: 200),
    };
    for (final MapEntry(key: name, value: build) in cases.entries) {
      testWidgets(name, (tester) async {
        useViewSize(tester, compactPhone);
        await tester.pumpWidget(inApp(Center(child: build())));

        final sizes = [
          for (final paragraph in tester.renderObjectList<RenderParagraph>(
            find.descendant(
              of: find.byType(Scaffold),
              matching: find.byType(RichText),
            ),
          ))
            paragraph.text.style?.fontSize ?? 14,
        ];
        expect(sizes, everyElement(greaterThanOrEqualTo(12)));
      });
    }
  });
}
