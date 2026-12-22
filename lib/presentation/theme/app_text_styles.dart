import 'package:flutter/widgets.dart';

import 'app_colors.dart';

abstract final class AppTextStyles {
  static const String fontFamily = 'Inter';

  /// Letter spacing as a share of the font size.
  static const double _display = -0.055;
  static const double _tight = -0.03;
  static const double _normal = -0.012;

  static const TextStyle base = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textPrimary,
    decoration: TextDecoration.none,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// A film's title at [size]; the larger the title, the closer its letters.
  static TextStyle filmTitle(double size, {double tracking = _display}) =>
      TextStyle(
        fontFamily: fontFamily,
        color: AppColors.textPrimary,
        decoration: TextDecoration.none,
        leadingDistribution: TextLeadingDistribution.even,
        fontSize: size,
        height: 1.1,
        fontWeight: FontWeight.w800,
        letterSpacing: size * tracking,
      );

  /// Screen heading on wide windows.
  static const TextStyle screenLarge = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textPrimary,
    decoration: TextDecoration.none,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 44,
    height: 52 / 44,
    fontWeight: FontWeight.w700,
    letterSpacing: -1.2,
  );

  /// Screen heading on phones.
  static const TextStyle screen = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textPrimary,
    decoration: TextDecoration.none,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 30,
    height: 38 / 30,
    fontWeight: FontWeight.w700,
    letterSpacing: -1.2,
  );

  /// A person's name on wide windows.
  static const TextStyle nameLarge = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textPrimary,
    decoration: TextDecoration.none,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 50,
    height: 58 / 50,
    fontWeight: FontWeight.w600,
    letterSpacing: -1,
  );

  /// A person's name on phones.
  static const TextStyle name = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textPrimary,
    decoration: TextDecoration.none,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 30,
    height: 38 / 30,
    fontWeight: FontWeight.w600,
    letterSpacing: -1,
  );

  /// Section heading on wide windows.
  static const TextStyle section = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textPrimary,
    decoration: TextDecoration.none,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 24,
    height: 30 / 24,
    fontWeight: FontWeight.w600,
    letterSpacing: 24 * _tight,
  );

  /// Section heading on phones, card and sheet titles.
  static const TextStyle subsection = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textPrimary,
    decoration: TextDecoration.none,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 20,
    height: 26 / 20,
    fontWeight: FontWeight.w600,
    letterSpacing: 20 * _normal,
  );

  static const TextStyle body = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textPrimary,
    decoration: TextDecoration.none,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w400,
    letterSpacing: 16 * _normal,
  );

  /// Buttons and names.
  static const TextStyle action = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textPrimary,
    decoration: TextDecoration.none,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 16,
    height: 20 / 16,
    fontWeight: FontWeight.w600,
    letterSpacing: 16 * _normal,
  );

  /// A film in one sentence, on wide windows.
  static const TextStyle lead = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textOnStill,
    decoration: TextDecoration.none,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 18,
    height: 26 / 18,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.15,
  );

  /// [lead] on tablets and in low windows.
  static const TextStyle leadMedium = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textOnStill,
    decoration: TextDecoration.none,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 16,
    height: 22 / 16,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.15,
  );

  /// [lead] on phones.
  static const TextStyle leadSmall = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textOnStill,
    decoration: TextDecoration.none,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.15,
  );

  /// A film's description on its page, on wide windows.
  static const TextStyle synopsisLarge = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textOnStill,
    decoration: TextDecoration.none,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 18,
    height: 28 / 18,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.2,
  );

  static const TextStyle synopsis = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textOnStill,
    decoration: TextDecoration.none,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w400,
    letterSpacing: 16 * _normal,
  );

  static const TextStyle cardTextLarge = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textOnStill,
    decoration: TextDecoration.none,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 17,
    height: 25 / 17,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.2,
  );

  static const TextStyle cardText = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textOnStill,
    decoration: TextDecoration.none,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 15,
    height: 21 / 15,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.2,
  );

  /// Initials in a large portrait.
  static const TextStyle monogram = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textPrimary,
    decoration: TextDecoration.none,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 26,
    height: 32 / 26,
    fontWeight: FontWeight.w600,
    letterSpacing: 26 * -0.03,
  );

  /// Short capitals above a heading.
  static const TextStyle eyebrow = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.accent,
    decoration: TextDecoration.none,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 11,
    height: 16 / 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.9,
  );

  static const TextStyle eyebrowSmall = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textCaption,
    decoration: TextDecoration.none,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 10,
    height: 13 / 10,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.8,
  );

  /// Under a poster on wide windows.
  static const TextStyle posterTitle = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textPrimary,
    decoration: TextDecoration.none,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 16,
    height: 20 / 16,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.4,
  );

  static const TextStyle posterTitleSmall = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textPrimary,
    decoration: TextDecoration.none,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.4,
  );

  static const TextStyle posterFacts = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textCaption,
    decoration: TextDecoration.none,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 14,
    height: 18 / 14,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
  );

  static const TextStyle posterFactsSmall = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textCaption,
    decoration: TextDecoration.none,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 12,
    height: 15 / 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
  );

  /// Year, genre and length beside a large title.
  static const TextStyle facts = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textOnStill,
    decoration: TextDecoration.none,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 16,
    height: 20 / 16,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
  );

  static const TextStyle factsSmall = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textOnStill,
    decoration: TextDecoration.none,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 14,
    height: 18 / 14,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
  );

  /// How many items a shelf holds.
  static const TextStyle count = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textCount,
    decoration: TextDecoration.none,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 14,
    height: 18 / 14,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
  );

  static const TextStyle fileSize = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textCaption,
    decoration: TextDecoration.none,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
  );

  static const TextStyle label = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textPrimary,
    decoration: TextDecoration.none,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
  );

  static const TextStyle meta = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textPrimary,
    decoration: TextDecoration.none,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
  );

  /// Supporting text under or beside the main content.
  static const TextStyle note = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textSecondary,
    decoration: TextDecoration.none,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
  );

  /// Playback time: digits keep their width while they change.
  static const TextStyle time = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textPrimary,
    decoration: TextDecoration.none,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const TextStyle caption = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textSecondary,
    decoration: TextDecoration.none,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
  );

  static const TextStyle captionStrong = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textPrimary,
    decoration: TextDecoration.none,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
  );

  /// A film's title in the player on wide windows.
  static const TextStyle playerTitleLarge = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textPrimary,
    decoration: TextDecoration.none,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 26,
    height: 32 / 26,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.85,
  );

  /// A film's title in the player on phones.
  static const TextStyle playerTitle = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textPrimary,
    decoration: TextDecoration.none,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 23,
    height: 26 / 23,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.75,
  );

  /// Year and genre under [playerTitleLarge].
  static const TextStyle playerFactsLarge = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textOnVideo,
    decoration: TextDecoration.none,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 14,
    height: 18 / 14,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
  );

  /// Year and genre under [playerTitle].
  static const TextStyle playerFacts = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textOnVideo,
    decoration: TextDecoration.none,
    leadingDistribution: TextLeadingDistribution.even,
    fontSize: 13,
    height: 16 / 13,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
  );

  /// Height of one line of [style] as [Text] draws it in [context], merged
  /// into the ambient [DefaultTextStyle] and at the user's text scale.
  static double lineHeightOf(BuildContext context, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(
        text: 'Ag',
        style: DefaultTextStyle.of(context).style.merge(style),
      ),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final height = painter.height;
    painter.dispose();
    return height;
  }
}
