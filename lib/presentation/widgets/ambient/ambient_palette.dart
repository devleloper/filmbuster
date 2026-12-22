import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/painting.dart';

import '../../../core/utils/tmdb_image_url.dart';
import '../../theme/app_colors.dart';
import 'ambient_tone.dart';

typedef PixelLoader = Future<ByteData?> Function(String path);

/// Remembers the ambient tone of pictures the app has shown.
///
/// Picture paths name immutable files, so an entry never goes stale; the
/// least recently used ones make room for new ones.
class AmbientPalette {
  AmbientPalette({PixelLoader loadPixels = _loadPixels})
    : _loadPixelsOf = loadPixels;

  /// Shared by all screens, so a film keeps its light from Home to its page.
  static final AmbientPalette shared = AmbientPalette();

  static const int capacity = 64;

  /// The bundled pictures come with tones picked by hand.
  static const Map<String, Color> _bundled = {
    'asset:assets/demo/images/big-buck-bunny-poster.webp':
        AppColors.ambientMoss,
    'asset:assets/demo/images/cosmos-laundromat-poster.webp':
        AppColors.ambientViolet,
    'asset:assets/demo/images/elephants-dream-poster.webp':
        AppColors.ambientRust,
    'asset:assets/demo/images/sintel-poster.webp': AppColors.ambientTeal,
    'asset:assets/demo/images/spring-poster.webp': AppColors.ambientAmber,
    'asset:assets/demo/images/tears-of-steel-poster.webp':
        AppColors.ambientOlive,
  };

  final PixelLoader _loadPixelsOf;
  final _tones = <String, Color>{};
  final _pending = <String, Future<Color>>{};

  /// The tone of the picture at [path] when it is already known.
  Color? peek(String? path) {
    if (path == null) return AmbientTone.graphite;
    final bundled = _bundled[path];
    if (bundled != null) return bundled;
    final tone = _tones.remove(path);
    if (tone != null) _tones[path] = tone;
    return tone;
  }

  /// The tone of the picture at [path], graphite when it cannot be read.
  Future<Color> toneOf(String? path) async {
    final known = peek(path);
    if (known != null || path == null) return known ?? AmbientTone.graphite;
    return _pending[path] ??= _analyse(path).whenComplete(() {
      _pending.remove(path);
    });
  }

  Future<Color> _analyse(String path) async {
    final ByteData? pixels;
    try {
      pixels = await _loadPixelsOf(path);
    } on Exception {
      // Not remembered: the picture may load next time.
      return AmbientTone.graphite;
    }
    final tone = pixels == null ? AmbientTone.graphite : AmbientTone.of(pixels);
    _tones[path] = tone;
    if (_tones.length > capacity) _tones.remove(_tones.keys.first);
    return tone;
  }

  static const int _sampleWidth = 48;

  static Future<ByteData?> _loadPixels(String path) async {
    final asset = TmdbImageUrl.bundledAsset(path);
    final url = TmdbImageUrl.build(
      path,
      size: TmdbImageUrl.posterSizeFor(_sampleWidth),
    );
    final ImageProvider source;
    if (asset != null) {
      source = AssetImage(asset);
    } else if (url != null) {
      source = CachedNetworkImageProvider(url);
    } else {
      return null;
    }

    final decoded = Completer<ui.Image>();
    final stream = ResizeImage(
      source,
      width: _sampleWidth,
    ).resolve(ImageConfiguration.empty);
    final listener = ImageStreamListener(
      (info, _) {
        if (decoded.isCompleted) {
          info.dispose();
        } else {
          decoded.complete(info.image);
        }
      },
      onError: (error, stackTrace) {
        if (!decoded.isCompleted) {
          decoded.completeError(
            error is Exception ? error : Exception('$error'),
            stackTrace,
          );
        }
      },
    );
    stream.addListener(listener);
    try {
      final image = await decoded.future;
      return await image.toByteData();
    } finally {
      stream.removeListener(listener);
    }
  }
}
