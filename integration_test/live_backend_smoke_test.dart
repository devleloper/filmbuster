import 'package:filmbuster/core/config/app_config.dart';
import 'package:filmbuster/l10n/l10n.dart';
import 'package:filmbuster/presentation/features/detail/view/detail_screen.dart';
import 'package:filmbuster/presentation/features/detail/widgets/detail_content.dart';
import 'package:filmbuster/presentation/widgets/app_mode_switch.dart';
import 'package:filmbuster/presentation/widgets/feedback/status_views.dart';
import 'package:filmbuster/presentation/widgets/movie_poster_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'support/app_driver.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group(
    'against a running backend',
    () {
      testWidgets('Cinema shows the live rails and a film opens in Detail', (
        tester,
      ) async {
        launchApp();

        await pumpUntilFound(tester, find.byType(AppModeSwitch));
        final l10n = tester.element(find.byType(AppModeSwitch)).l10n;
        await _enterCinema(tester, l10n);
        await pumpUntilFound(tester, find.text(l10n.homePopular));

        await pumpUntilFound(tester, find.byType(MoviePosterCard));
        final card = find.byType(MoviePosterCard).first;
        final title = tester.widget<MoviePosterCard>(card).movie.title;
        await tester.ensureVisible(card);
        await pumpUntil(
          tester,
          () => card.hitTestable().evaluate().isNotEmpty,
          description: 'the first poster to take taps',
        );
        await tester.tap(card);

        await pumpUntilFound(tester, find.byType(DetailScreen));
        await pumpUntilFound(tester, find.byType(DetailContent));
        expect(find.byType(ErrorStateView), findsNothing);
        expect(
          find.descendant(
            of: find.byType(DetailContent),
            matching: find.text(title),
          ),
          findsWidgets,
        );
      });
    },
    skip: AppConfig.baseUrl == null
        ? 'Needs a backend: run with --dart-define=API_BASE_URL=<url>'
        : false,
  );
}

/// Accepts the note that comes before the first visit. A device that has been
/// in Cinema before starts there.
Future<void> _enterCinema(WidgetTester tester, AppLocalizations l10n) async {
  final popular = find.text(l10n.homePopular);
  final demoFilms = find.text(l10n.homeOpenMovies);
  await pumpUntil(
    tester,
    () => popular.evaluate().isNotEmpty || demoFilms.evaluate().isNotEmpty,
    description: 'Home of either mode',
  );
  if (popular.evaluate().isNotEmpty) return;

  await tester.tap(find.text(l10n.modeCinema));
  final accept = find.text(l10n.consentContinue);
  await pumpUntil(
    tester,
    () =>
        popular.evaluate().isNotEmpty ||
        accept.hitTestable().evaluate().isNotEmpty,
    description: 'the note about Cinema or its Home',
  );
  if (accept.evaluate().isNotEmpty) await tester.tap(accept);
}
