import 'package:flutter/widgets.dart';

/// Blurred pill of light filling its box; the blur spreads past the edges.
class LightSpot extends StatelessWidget {
  const LightSpot({
    super.key,
    required this.color,
    required this.opacity,
    required this.blur,
  });

  final Color color;
  final double opacity;

  /// Standard deviation of the blur.
  final double blur;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: CustomPaint(
      painter: _LightPainter(color.withValues(alpha: opacity), blur),
      size: Size.infinite,
    ),
  );
}

class _LightPainter extends CustomPainter {
  const _LightPainter(this.color, this.blur);

  final Color color;
  final double blur;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Offset.zero & size,
        Radius.circular(size.shortestSide / 2),
      ),
      Paint()
        ..color = color
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur),
    );
  }

  @override
  bool shouldRepaint(_LightPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.blur != blur;
}
