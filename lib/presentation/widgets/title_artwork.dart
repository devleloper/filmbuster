import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../domain/models/title_artwork.dart';
import '../theme/app_theme.dart';
import 'film_title.dart';

/// Displays an official localized transparent film Title Artwork (Clear Logo)
/// with adaptive proportions, zero layout shift, smooth fade-in, Retina
/// crispness, contrast safety, accessibility semantics, and graceful fallback
/// to [FilmTitle].
class TitleArtworkView extends StatefulWidget {
  const TitleArtworkView({
    super.key,
    required this.title,
    required this.artwork,
    required this.compact,
    required this.fallbackSize,
    required this.fallbackMinSize,
  });

  final String title;
  final TitleArtwork? artwork;
  final bool compact;
  final double fallbackSize;
  final double fallbackMinSize;

  /// Computes a bounded display box for [aspectRatio] within [maxWidth] so
  /// wide, standard, square, and vertical logos stay balanced without ever
  /// stretching, clipping, or overlapping adjacent detail controls.
  static Size layoutBoxFor({
    required double aspectRatio,
    required double maxWidth,
    required bool compact,
  }) {
    final safeRatio = aspectRatio.clamp(0.4, 14.0);
    final maxHeight = compact ? 76.0 : 128.0;
    final minHeight = compact ? 38.0 : 56.0;
    final widthCap = compact
        ? math.min(maxWidth, 260.0)
        : math.min(maxWidth, 440.0);

    // Tall / square logos need tighter width so they don't dominate vertically.
    final targetMaxH = safeRatio < 1.2
        ? (compact ? 68.0 : 108.0)
        : safeRatio > 3.5
        ? (compact ? 58.0 : 96.0)
        : maxHeight;

    var width = widthCap;
    var height = width / safeRatio;
    if (height > targetMaxH) {
      height = targetMaxH;
      width = height * safeRatio;
    }
    if (height < minHeight && minHeight * safeRatio <= widthCap) {
      height = minHeight;
      width = height * safeRatio;
    }
    return Size(width.clamp(48.0, widthCap), height.clamp(28.0, targetMaxH));
  }

  @override
  State<TitleArtworkView> createState() => _TitleArtworkViewState();
}

class _TitleArtworkViewState extends State<TitleArtworkView> {
  bool _useProxyFallback = false;
  bool _failed = false;

  @override
  void didUpdateWidget(covariant TitleArtworkView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.artwork != widget.artwork) {
      _useProxyFallback = false;
      _failed = false;
    }
  }

  void _handleLoadError() {
    final proxy = widget.artwork?.proxyUrl;
    if (!_useProxyFallback && proxy != null && proxy.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_useProxyFallback) {
          setState(() => _useProxyFallback = true);
        }
      });
      return;
    }
    if (!_failed) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_failed) {
          setState(() => _failed = true);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final artwork = widget.artwork;
    if (artwork == null || _failed) {
      return Semantics(
        header: true,
        child: FilmTitle(
          widget.title,
          size: widget.fallbackSize,
          minSize: widget.fallbackMinSize,
        ),
      );
    }

    final activeUrl =
        (_useProxyFallback &&
            artwork.proxyUrl != null &&
            artwork.proxyUrl!.isNotEmpty)
        ? artwork.proxyUrl!
        : artwork.url;

    return Semantics(
      header: true,
      label: widget.title,
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxW = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : (widget.compact ? 260.0 : 440.0);
          final box = TitleArtworkView.layoutBoxFor(
            aspectRatio: artwork.aspectRatio,
            maxWidth: maxW,
            compact: widget.compact,
          );
          final dpr = math.min(MediaQuery.devicePixelRatioOf(context), 3.0);
          final decodeWidth = (box.width * dpr).ceil();

          return SizedBox(
            width: box.width,
            height: box.height,
            child: Align(
              alignment: AlignmentDirectional.bottomStart,
              child: _buildLogoImage(activeUrl, box, decodeWidth),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLogoImage(String url, Size box, int decodeWidth) {
    final placeholder = SizedBox(width: box.width, height: box.height);
    if (kIsWeb) {
      return Image.network(
        url,
        key: ValueKey('logo-$url'),
        width: box.width,
        height: box.height,
        fit: BoxFit.contain,
        alignment: AlignmentDirectional.bottomStart,
        filterQuality: FilterQuality.high,
        gaplessPlayback: true,
        excludeFromSemantics: true,
        frameBuilder: (_, child, frame, wasSync) {
          if (wasSync) return child;
          return AnimatedOpacity(
            opacity: frame == null ? 0 : 1,
            duration: AppDurations.artwork,
            curve: AppCurves.enter,
            child: child,
          );
        },
        errorBuilder: (_, _, _) {
          _handleLoadError();
          return placeholder;
        },
      );
    }

    return CachedNetworkImage(
      key: ValueKey('logo-$url'),
      imageUrl: url,
      width: box.width,
      height: box.height,
      fit: BoxFit.contain,
      alignment: Alignment.bottomLeft,
      filterQuality: FilterQuality.high,
      memCacheWidth: decodeWidth,
      fadeInDuration: AppDurations.artwork,
      fadeInCurve: AppCurves.enter,
      placeholder: (_, _) => placeholder,
      errorWidget: (_, _, _) {
        _handleLoadError();
        return placeholder;
      },
    );
  }
}
