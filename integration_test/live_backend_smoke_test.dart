import 'package:filmbuster/core/config/app_config.dart';
import 'package:filmbuster/presentation/features/detail/view/detail_screen.dart';
import 'package:filmbuster/presentation/features/detail/widgets/detail_content.dart';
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
      testWidgets('Home shows the live rails and a film opens in Detail', (
        tester,
      ) async {
        launchApp();

        await pumpUntilFound(tester, find.text('Popular'));
        expect(find.text('Demo catalog'), findsNothing);

        final card = find.byType(MoviePosterCard).first;
        await pumpUntilFound(tester, card);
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
