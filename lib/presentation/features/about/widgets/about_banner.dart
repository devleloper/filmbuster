import 'package:flutter/widgets.dart';

import '../../../../core/utils/responsive.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_logo.dart';
import '../../../widgets/media_image.dart';

/// The app's logo on a film's still that fades out behind it.
class AboutBanner extends StatelessWidget {
  const AboutBanner({super.key, required this.stillPath});

  /// Null leaves the logo on a plain background.
  final String? stillPath;

  static const double _height = 114;
  static const double _wideHeight = 168;

  static const double _logoWidth = 139;
  static const double _wideLogoWidth = 224;
  static const double _logoAspectRatio = 190 / 35.27;

  static final LinearGradient _fade = LinearGradient(
    stops: const [0, 0.35, 0.83],
    colors: [
      for (final alpha in const [0.96, 0.68, 0.0])
        AppColors.background.withValues(alpha: alpha),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final compact = ResponsiveLayout.of(context).isCompact;
    final height = compact ? _height : _wideHeight;
    final logoWidth = compact ? _logoWidth : _wideLogoWidth;
    return ClipRRect(
      borderRadius: AppRadius.cardLargeAll,
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            LayoutBuilder(
              builder: (context, constraints) => MediaImage.backdrop(
                path: stillPath,
                width: constraints.maxWidth,
                height: height,
                fallback: const ColoredBox(color: AppColors.background),
              ),
            ),
            DecoratedBox(decoration: BoxDecoration(gradient: _fade)),
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(left: AppSpacing.xl),
                child: AppLogo(
                  width: logoWidth,
                  height: logoWidth / _logoAspectRatio,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
