import 'package:filmbuster/domain/models/tmdb_movie_details.dart';
import 'package:filmbuster/presentation/features/detail/bloc/detail_cubit.dart';
import 'package:filmbuster/presentation/features/detail/widgets/detail_content.dart';
import 'package:filmbuster/presentation/features/detail/widgets/detail_shimmer.dart';
import 'package:filmbuster/presentation/widgets/feedback/shimmer_placeholder.dart';
import 'package:filmbuster/presentation/widgets/no_poster_placeholder.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/app.dart';
import '../../../support/test_view.dart';

void main() {
  for (final window in const [
    compactPhone,
    Size(390, 844),
    Size(844, 390),
    Size(768, 1024),
    Size(1440, 900),
  ]) {
    testWidgets('holds the place of the poster in a '
        '${window.width.toInt()}x${window.height.toInt()} window', (
      tester,
    ) async {
      useViewSize(tester, window);
      await tester.pumpWidget(inApp(const DetailShimmer()));
      expect(tester.takeException(), isNull);
      final placeholder = tester.getRect(find.byType(ShimmerBox).first);

      await tester.pumpWidget(
        inApp(
          DetailContent(
            detail: const TmdbMovieDetails(id: 1, title: 'Dune'),
            sources: const SourcesLoaded(),
            onBack: () {},
            onPlay: () {},
            onRetrySources: () {},
          ),
        ),
      );

      expect(placeholder, tester.getRect(find.byType(NoPosterPlaceholder)));
    });
  }
}
