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

  static const Color background = Color(0xFF090B10);
  static const Color surface = Color(0xFF161619);

  /// Cards that carry a film's still.
  static const Color card = Color(0xFF121922);
  static const Color surfaceRaised = Color(0xFF222226);
  static const Color surfaceHover = Color(0xFF2C2C31);

  /// Fills of blurred panels: clear for buttons on a picture, dense where
  /// text has to be read. [glassOpaque] replaces them when blur is off.
  static const Color glassClear = Color(0x66151922);
  static const Color glass = Color(0x94151922);
  static const Color glassDense = Color(0xDB151922);
  static const Color glassOpaque = Color(0xFF1D2128);
  static const Color glassBorder = Color(0x26FFFFFF);

  /// The dark end of the fill behind a person's initials.
  static const Color monogramShade = Color(0xFF1E2433);

  static const Color field = Color(0xD6282E39);
  static const Color optionFill = Color(0x0AB7CBFF);

  static const Color border = Color(0x17F7F7F8);
  static const Color borderStrong = Color(0x3DF7F7F8);
  static const Color posterBorder = Color(0x2EFFFFFF);
  static const Color stillBorder = Color(0x1FFFFFFF);
  static const Color divider = Color(0xFF333337);

  /// Fill of the selected item inside a panel.
  static const Color selectedFill = Color(0x17F7F7F8);

  static const Color textPrimary = Color(0xFFF7F7F8);
  static const Color textSecondary = Color(0xFFB5B5BD);

  /// Running text and facts on a film's still.
  static const Color textOnStill = Color(0xFFE3E5EC);
  static const Color textCaption = Color(0xFFC0C4CE);
  static const Color textCount = Color(0xFF9FA5B1);
  static const Color textDisabled = Color(0x73F7F7F8);

  /// Inactive dots and tracks: 4.4:1 against [background].
  static const Color indicator = Color(0xFF77777D);

  static const Color focus = Color(0xFFFFFFFF);
  static const Color error = Color(0xFFFF8787);

  static const Color black = Color(0xFF000000);
  static const Color transparent = Color(0x00000000);

  /// Steps by which a still fades into [background].
  static const Color backgroundClear = Color(0x00090B10);
  static const Color shadow = Color(0x3D000000);
  static const Color shadowStrong = Color(0x7A000000);

  static const Color scrimFaint = Color(0x40000000);
  static const Color scrimSoft = Color(0x80000000);
  static const Color scrimMedium = Color(0x99000000);
  static const Color scrimModal = Color(0xAD000000);
  static const Color scrimStrong = Color(0xCC000000);

  /// Light behind the bundled films, picked by hand from their pictures.
  static const Color ambientAmber = Color(0xFFAB5026);
  static const Color ambientTeal = Color(0xFF24687A);
  static const Color ambientMoss = Color(0xFF627936);
  static const Color ambientRust = Color(0xFF83462C);
  static const Color ambientOlive = Color(0xFF656042);
  static const Color ambientViolet = Color(0xFF534C8B);

  /// Light behind pictures without a colour of their own.
  static const Color ambientSlate = Color(0xFF445461);

  /// Light at the top of screens that show no single film.
  static const Color ambientScreen = Color(0xFF255269);

  static const Color selection = Color(0x4DF7C705);

  /// Focus fill for Material infrastructure. Composited over [background] it
  /// keeps 3:1 against it and 4.5:1 for white text on top.
  static const Color focusFill = Color(0x80F7C705);

  /// The page around the video on an upright phone, and the tint that keeps
  /// the controls readable over the film's reflection on it.
  static const Color playerBackground = Color(0xFF06090E);
  static const Color playerTintTop = Color(0x78080F15);
  static const Color playerTintMiddle = Color(0x4D0D222B);
  static const Color playerTintBottom = Color(0xFA06090E);

  /// Year and genre over a video.
  static const Color textOnVideo = Color(0xFFCED3D9);

  /// The part of a film's timeline that is still ahead.
  static const Color timeline = Color(0x4DEFF3F6);

  /// Light that a yellow control throws around itself.
  static const Color accentGlow = Color(0x40F7C705);
}
