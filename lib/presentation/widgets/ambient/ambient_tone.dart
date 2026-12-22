import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/painting.dart';

import '../../theme/app_colors.dart';

/// Picks the colour a picture would throw on a dark wall: its most present
/// hue at a brightness that keeps white text readable.
abstract final class AmbientTone {
  /// Used for pictures without a colour of their own.
  static const Color graphite = AppColors.ambientSlate;

  static const int _hueBuckets = 12;
  static const double _darkest = 0.12;
  static const double _lightest = 0.88;
  static const double _minShare = 0.05;
  static const double _greyWeight = 0.02;
  static const double _minSaturation = 0.08;
  static const double _maxSaturation = 0.6;
  static const double _minLightness = 0.25;
  static const double _maxLightness = 0.37;
  static const double _backgroundShare = 0.06;

  /// The tone of a picture given as RGBA bytes.
  static Color of(ByteData rgba) {
    final pixels = rgba.lengthInBytes ~/ 4;
    final buckets = List.generate(_hueBuckets, (_) => _Bucket());
    var kept = 0;
    for (var i = 0; i < pixels; i++) {
      final color = Color.fromARGB(
        0xFF,
        rgba.getUint8(i * 4),
        rgba.getUint8(i * 4 + 1),
        rgba.getUint8(i * 4 + 2),
      );
      final hsl = HSLColor.fromColor(color);
      if (hsl.lightness < _darkest || hsl.lightness > _lightest) continue;
      kept++;
      final vividness =
          hsl.saturation * (1 - (2 * hsl.lightness - 1).abs()) + _greyWeight;
      buckets[(hsl.hue / 360 * _hueBuckets).floor() % _hueBuckets].add(
        color,
        vividness,
      );
    }
    if (kept < pixels * _minShare) return graphite;

    final dominant = HSLColor.fromColor(
      buckets.reduce((a, b) => a.weight >= b.weight ? a : b).average,
    );
    if (dominant.saturation < _minSaturation) return graphite;
    final tone = dominant
        .withSaturation(math.min(dominant.saturation, _maxSaturation))
        .withLightness(dominant.lightness.clamp(_minLightness, _maxLightness))
        .toColor();
    return Color.lerp(tone, AppColors.background, _backgroundShare)!;
  }
}

class _Bucket {
  double weight = 0;
  double _red = 0;
  double _green = 0;
  double _blue = 0;

  void add(Color color, double by) {
    weight += by;
    _red += color.r * by;
    _green += color.g * by;
    _blue += color.b * by;
  }

  Color get average => Color.from(
    alpha: 1,
    red: _red / weight,
    green: _green / weight,
    blue: _blue / weight,
  );
}
