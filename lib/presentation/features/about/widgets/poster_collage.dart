import 'package:flutter/widgets.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/media_image.dart';

/// Decorative rows of posters. Touches and scrolling pass through it.
class PosterCollage extends StatelessWidget {
  const PosterCollage({super.key, required this.posterPaths});

  final List<String> posterPaths;

  static const double width =
      _columns * _posterWidth + (_columns - 1) * AppSpacing.md;

  static const int _columns = 3;
  static const int _rows = 2;
  static const double _posterWidth = 110;
  static const double _posterHeight = 165;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: SizedBox(
      width: width,
      child: Wrap(
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.xl,
        children: [
          for (final path in posterPaths.take(_columns * _rows))
            Container(
              foregroundDecoration: BoxDecoration(
                borderRadius: AppRadius.cardAll,
                border: Border.all(color: AppColors.posterBorder),
              ),
              child: ClipRRect(
                borderRadius: AppRadius.cardAll,
                child: MediaImage(
                  path: path,
                  width: _posterWidth,
                  height: _posterHeight,
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
