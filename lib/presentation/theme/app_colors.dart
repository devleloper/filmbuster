import 'package:flutter/painting.dart';

abstract final class AppColors {
  /// Brand yellow. It marks actions and selection and never follows the film.
  static const Color accent = Color(0xFFF7C705);
  static const Color accentHover = Color(0xFFFFDA46);
  static const Color accentPressed = Color(0xFFD4AA07);

  /// Fill of the chosen option in a list.
  static const Color accentTint = Color(0x1CF7C705);
  static const Color accentBorder = Color(0x66F7C705);
  static const Color onAccent = Color(0xFF101010);

  static const Color background = Color(0xFF0D0D0D);
  static const Color surface = Color(0xFF181818);

  /// Cards that carry a film's still.
  static const Color card = Color(0xFF161616);
  static const Color surfaceRaised = Color(0xFF242424);
  static const Color surfaceHover = Color(0xFF2E2E2E);

  /// Fills of blurred panels: clear for buttons on a picture, dense where
  /// text has to be read. [glassOpaque] replaces them when blur is off.
  static const Color glassClear = Color(0x661A1A1A);
  static const Color glass = Color(0x941A1A1A);
  static const Color glassDense = Color(0xDB1A1A1A);
  static const Color glassOpaque = Color(0xFF222222);
  static const Color glassBorder = Color(0x26FFFFFF);

  static const Color field = Color(0xD62E2E2E);
  static const Color optionFill = Color(0x0AFFFFFF);

  static const Color border = Color(0x17F7F7F7);
  static const Color borderStrong = Color(0x3DF7F7F7);
  static const Color posterBorder = Color(0x2EFFFFFF);
  static const Color stillBorder = Color(0x1FFFFFFF);
  static const Color divider = Color(0xFF353535);

  /// Fill of the selected item inside a panel.
  static const Color selectedFill = Color(0x17F7F7F7);

  static const Color textPrimary = Color(0xFFF7F7F7);
  static const Color textSecondary = Color(0xFFB8B8B8);

  /// Running text and facts on a film's still.
  static const Color textOnStill = Color(0xFFE6E6E6);
  static const Color textCaption = Color(0xFFC4C4C4);
  static const Color textCount = Color(0xFFA6A6A6);
  static const Color textDisabled = Color(0x73F7F7F7);

  /// Inactive dots and tracks: 3:1 even on glass over a white desktop.
  static const Color indicator = Color(0xFF868686);

  static const Color focus = Color(0xFFFFFFFF);
  static const Color error = Color(0xFFFF8787);

  static const Color black = Color(0xFF000000);
  static const Color transparent = Color(0x00000000);

  /// Steps by which a still fades into [background].
  static const Color backgroundClear = Color(0x000D0D0D);
  static const Color shadow = Color(0x3D000000);
  static const Color shadowStrong = Color(0x7A000000);

  static const Color scrimFaint = Color(0x40000000);
  static const Color scrimSoft = Color(0x80000000);
  static const Color scrimMedium = Color(0x99000000);
  static const Color scrimModal = Color(0xAD000000);
  static const Color scrimStrong = Color(0xCC000000);

  /// Soft light behind films and at the top of screens: a dim, warm [accent].
  static const Color ambient = Color(0xFF8F5A12);

  static const Color selection = Color(0x4DF7C705);

  /// Focus fill for Material infrastructure. Composited over [background] it
  /// keeps 3:1 against it and 4.5:1 for white text on top.
  static const Color focusFill = Color(0x80F7C705);

  /// The page around the video on an upright phone, and the tint that keeps
  /// the controls readable over the film's reflection on it.
  static const Color playerBackground = Color(0xFF080808);
  static const Color playerTintTop = Color(0x780D0D0D);
  static const Color playerTintMiddle = Color(0x4D1A1A1A);
  static const Color playerTintBottom = Color(0xFA080808);

  /// Year and genre over a video.
  static const Color textOnVideo = Color(0xFFD2D2D2);

  /// The part of a film's timeline that is still ahead.
  static const Color timeline = Color(0x4DF3F3F3);

  /// Light that a yellow control throws around itself.
  static const Color accentGlow = Color(0x40F7C705);
}
