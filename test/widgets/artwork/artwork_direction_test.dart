import 'package:filmbuster/domain/models/tmdb_movie_details.dart';
import 'package:filmbuster/presentation/widgets/artwork/artwork_direction.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/disk_assets.dart';

void main() {
  final films = bundledCatalogContents().movies.values;

  const tall = Size(390, 517);
  const wide = Size(994, 765);

  ArtworkDirection directionOf(String title) => ArtworkDirection.of(
    films.firstWhere((film) => film.title == title).backdropPath,
  );

  test('a still from a server is centred', () {
    for (final path in ['/still.jpg', null]) {
      final direction = ArtworkDirection.of(path);

      expect(direction.alignmentIn(tall), Alignment.center, reason: '$path');
      expect(direction.isNarrow, isFalse, reason: '$path');
    }
  });

  test('Sintel, who stands far left, stays in view and beside the text', () {
    final sintel = directionOf('Sintel');

    expect(sintel.alignmentIn(tall).x, lessThan(-0.5));
    expect(sintel.isNarrow, isTrue);
  });

  test('the right side of the Cosmos Laundromat still stays in view', () {
    final laundromat = directionOf('Cosmos Laundromat');

    expect(laundromat.alignmentIn(tall).x, greaterThan(0.5));
    expect(laundromat.isNarrow, isFalse);
  });

  test('a wide frame shows the middle of every still', () {
    for (final TmdbMovieDetails(:title, :backdropPath) in films) {
      expect(
        ArtworkDirection.of(backdropPath).alignmentIn(wide),
        Alignment.center,
        reason: title,
      );
    }
  });

  test('no bundled still slides past its edges', () {
    for (final TmdbMovieDetails(:title, :backdropPath) in films) {
      final alignment = ArtworkDirection.of(backdropPath).subject;

      expect(alignment.x, inInclusiveRange(-1, 1), reason: title);
      expect(alignment.y, inInclusiveRange(-1, 1), reason: title);
    }
  });
}
