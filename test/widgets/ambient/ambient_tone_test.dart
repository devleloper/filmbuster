import 'dart:typed_data';

import 'package:filmbuster/presentation/widgets/ambient/ambient_tone.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

const _teal = Color(0xFF2E7D8C);
const _nearBlack = Color(0xFF0A0A0A);
const _nearWhite = Color(0xFFF5F5F5);

/// RGBA bytes of a picture with the given number of pixels of each colour.
ByteData _picture(Map<Color, int> pixels) {
  final bytes = BytesBuilder();
  for (final MapEntry(key: color, value: count) in pixels.entries) {
    final argb = color.toARGB32();
    final rgba = [argb >> 16 & 0xFF, argb >> 8 & 0xFF, argb & 0xFF, 0xFF];
    for (var i = 0; i < count; i++) {
      bytes.add(rgba);
    }
  }
  return ByteData.sublistView(bytes.takeBytes());
}

HSLColor _toneOf(Map<Color, int> pixels) =>
    HSLColor.fromColor(AmbientTone.of(_picture(pixels)));

void main() {
  test('near-black and near-white pixels do not affect the tone', () {
    final plain = AmbientTone.of(_picture({_teal: 10}));

    expect(
      AmbientTone.of(_picture({_nearBlack: 60, _teal: 10, _nearWhite: 30})),
      plain,
    );
  });

  test('keeps the hue of the most present colour', () {
    const orange = Color(0xFFC06020);

    final tone = _toneOf({orange: 20, _teal: 80});

    expect(tone.hue, closeTo(HSLColor.fromColor(_teal).hue, 5));
  });

  test('a vivid colour outweighs a larger dull one', () {
    const vividOrange = Color(0xFFE06010);
    const dullBlue = Color(0xFF6A7078);

    final tone = _toneOf({vividOrange: 30, dullBlue: 70});

    expect(tone.hue, closeTo(HSLColor.fromColor(vividOrange).hue, 5));
  });

  test('caps the saturation and brightness of a glaring picture', () {
    final tone = _toneOf({const Color(0xFFFF4040): 10});

    expect(tone.saturation, lessThanOrEqualTo(0.61));
    expect(tone.lightness, lessThanOrEqualTo(0.38));
  });

  test('lifts a dark picture until its colour shows', () {
    const darkBlue = Color(0xFF0A1A40);

    final tone = _toneOf({darkBlue: 10});

    expect(tone.lightness, greaterThan(0.2));
    expect(tone.hue, closeTo(HSLColor.fromColor(darkBlue).hue, 5));
  });

  for (final (name, pixels) in [
    ('greyscale', {const Color(0xFF808080): 10}),
    ('almost entirely black', {_nearBlack: 97, _teal: 3}),
  ]) {
    test('gives a picture that is $name the neutral tone', () {
      expect(AmbientTone.of(_picture(pixels)), AmbientTone.graphite);
    });
  }
}
