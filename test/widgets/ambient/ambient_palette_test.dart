@Timeout(Duration(seconds: 5))
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:filmbuster/presentation/widgets/ambient/ambient_palette.dart';
import 'package:filmbuster/presentation/widgets/ambient/ambient_tone.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/disk_assets.dart';

final _tealPixel = ByteData.sublistView(
  Uint8List.fromList([0x2E, 0x7D, 0x8C, 0xFF]),
);

/// Answers with a teal pixel and records which pictures were read.
class _PictureReader {
  final read = <String>[];

  Future<ByteData?> call(String path) async {
    read.add(path);
    return _tealPixel;
  }
}

void main() {
  test('analyses a picture once and remembers its tone', () async {
    final reader = _PictureReader();
    final palette = AmbientPalette(loadPixels: reader.call);
    expect(palette.peek('/dune.jpg'), isNull);

    final tone = await palette.toneOf('/dune.jpg');

    expect(tone, AmbientTone.of(_tealPixel));
    expect(palette.peek('/dune.jpg'), tone);
    expect(await palette.toneOf('/dune.jpg'), tone);
    expect(reader.read, ['/dune.jpg']);
  });

  test('two requests for a picture still loading share one read', () async {
    final pixels = Completer<ByteData?>();
    var reads = 0;
    final palette = AmbientPalette(
      loadPixels: (_) {
        reads++;
        return pixels.future;
      },
    );

    final tones = [palette.toneOf('/dune.jpg'), palette.toneOf('/dune.jpg')];
    pixels.complete(_tealPixel);

    expect(await Future.wait(tones), [
      AmbientTone.of(_tealPixel),
      AmbientTone.of(_tealPixel),
    ]);
    expect(reads, 1);
  });

  test('a picture that fails to load gets the neutral tone until it can be '
      'read', () async {
    var online = false;
    final palette = AmbientPalette(
      loadPixels: (_) async =>
          online ? _tealPixel : throw Exception('no connection'),
    );

    expect(await palette.toneOf('/dune.jpg'), AmbientTone.graphite);

    online = true;
    expect(await palette.toneOf('/dune.jpg'), AmbientTone.of(_tealPixel));
  });

  test('a picture without pixels gets the neutral tone', () async {
    final palette = AmbientPalette(loadPixels: (_) async => null);

    expect(await palette.toneOf('/dune.jpg'), AmbientTone.graphite);
  });

  test('a film without a picture gets the neutral tone at once', () async {
    final reader = _PictureReader();
    final palette = AmbientPalette(loadPixels: reader.call);

    expect(palette.peek(null), AmbientTone.graphite);
    expect(await palette.toneOf(null), AmbientTone.graphite);
    expect(reader.read, isEmpty);
  });

  test('every bundled poster has a tone of its own without being read', () {
    final palette = AmbientPalette(
      loadPixels: (path) => fail('$path was read'),
    );
    final films = bundledCatalogContents().movies.values;

    final tones = {
      for (final film in films) film.title: palette.peek(film.posterPath),
    };

    expect(tones.values, everyElement(isNotNull), reason: '$tones');
    expect(tones.values, isNot(contains(AmbientTone.graphite)));
    expect(tones.values.toSet(), hasLength(films.length), reason: '$tones');
  });

  test('forgets the least recently used picture when full', () async {
    final palette = AmbientPalette(loadPixels: _PictureReader().call);
    for (var i = 0; i < AmbientPalette.capacity; i++) {
      await palette.toneOf('/$i.jpg');
    }
    palette.peek('/0.jpg');

    await palette.toneOf('/new.jpg');

    expect(palette.peek('/0.jpg'), isNotNull);
    expect(palette.peek('/1.jpg'), isNull);
    expect(palette.peek('/new.jpg'), isNotNull);
  });
}
