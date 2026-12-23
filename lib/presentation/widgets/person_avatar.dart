import 'package:flutter/widgets.dart';

import '../theme/app_theme.dart';
import 'media_image.dart';

/// Round portrait, or the initials when there is no picture.
class PersonAvatar extends StatelessWidget {
  const PersonAvatar({
    super.key,
    required this.name,
    required this.profilePath,
    required this.size,
    this.initialsStyle = AppTextStyles.action,
  });

  final String name;
  final String? profilePath;
  final double size;

  final TextStyle initialsStyle;

  /// First letters of the first and last words of [name].
  @visibleForTesting
  static String initialsOf(String name) {
    final words = name.trim().split(RegExp(r'\s+'));
    final ends = words.length > 1 ? [words.first, words.last] : words;
    return [
      for (final word in ends)
        if (word.isNotEmpty) word.characters.first.toUpperCase(),
    ].join();
  }

  @override
  Widget build(BuildContext context) {
    final initials = DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.surfaceHover, AppColors.surface],
        ),
      ),
      child: Center(
        child: Text(
          initialsOf(name),
          style: initialsStyle,
          textScaler: TextScaler.noScaling,
        ),
      ),
    );
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.borderStrong),
      ),
      child: ClipOval(
        child: MediaImage(
          path: profilePath,
          width: size,
          height: size,
          placeholder: initials,
          fallback: initials,
        ),
      ),
    );
  }
}
