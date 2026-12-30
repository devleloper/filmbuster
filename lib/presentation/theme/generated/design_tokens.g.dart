// GENERATED FILE — DO NOT EDIT DIRECTLY.
// Source: shared/design-tokens/{primitives,semantic,component}.json
// Run `make generate-design` to regenerate.

import 'package:flutter/animation.dart';

/// Generated semantic color palette synced with Web CSS & TS tokens.
abstract final class GeneratedDesignColors {
  static const Color accent = Color(0xFFF7C705);
  static const Color accentHover = Color(0xFFFFDA46);
  static const Color accentPressed = Color(0xFFD4AA07);
  static const Color accentTint = Color(0x1CF7C705);
  static const Color accentBorder = Color(0x66F7C705);
  static const Color accentGlow = Color(0x40F7C705);
  static const Color onAccent = Color(0xFF101010);
  static const Color background = Color(0xFF0D0D0D);
  static const Color backgroundClear = Color(0x000D0D0D);
  static const Color surface = Color(0xFF181818);
  static const Color card = Color(0xFF161616);
  static const Color surfaceRaised = Color(0xFF242424);
  static const Color surfaceHover = Color(0xFF2E2E2E);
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
  static const Color selectedFill = Color(0x17F7F7F7);
  static const Color textPrimary = Color(0xFFF7F7F7);
  static const Color textSecondary = Color(0xFFB8B8B8);
  static const Color textOnStill = Color(0xFFE6E6E6);
  static const Color textCaption = Color(0xFFC4C4C4);
  static const Color textCount = Color(0xFFA6A6A6);
  static const Color textDisabled = Color(0x73F7F7F7);
  static const Color textOnVideo = Color(0xFFD2D2D2);
  static const Color indicator = Color(0xFF868686);
  static const Color focus = Color(0xFFFFFFFF);
  static const Color focusFill = Color(0x80F7C705);
  static const Color selection = Color(0x4DF7C705);
  static const Color error = Color(0xFFFF8787);
  static const Color success = Color(0xFF4ADE80);
  static const Color ambient = Color(0xFF8F5A12);
  static const Color black = Color(0xFF000000);
  static const Color shadow = Color(0x3D000000);
  static const Color shadowStrong = Color(0x7A000000);
  static const Color scrimFaint = Color(0x40000000);
  static const Color scrimSoft = Color(0x80000000);
  static const Color scrimMedium = Color(0x99000000);
  static const Color scrimModal = Color(0xAD000000);
  static const Color scrimStrong = Color(0xCC000000);
  static const Color playerBackground = Color(0xFF080808);
  static const Color playerTintTop = Color(0x780D0D0D);
  static const Color playerTintMiddle = Color(0x4D1A1A1A);
  static const Color playerTintBottom = Color(0xFA080808);
  static const Color timeline = Color(0x4DF3F3F3);
}

/// Generated spacing scale synced with Web.
abstract final class GeneratedDesignSpacing {
  static const double xxxs = 2;
  static const double xxs = 4;
  static const double xs = 6;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
  static const double giant = 48;
}

/// Generated corner radius scale synced with Web.
abstract final class GeneratedDesignRadius {
  static const double sm = 8;
  static const double control = 14;
  static const double card = 14;
  static const double cardLarge = 18;
  static const double panel = 22;
  static const double sheet = 26;
  static const double panelLarge = 28;
  static const double pill = 999;
}

/// Generated animation durations synced with Web.
abstract final class GeneratedDesignDurations {
  static const Duration instant = Duration(milliseconds: 100);
  static const Duration press = Duration(milliseconds: 120);
  static const Duration release = Duration(milliseconds: 140);
  static const Duration playerPanel = Duration(milliseconds: 150);
  static const Duration hover = Duration(milliseconds: 180);
  static const Duration fast = Duration(milliseconds: 200);
  static const Duration dialogEnter = Duration(milliseconds: 200);
  static const Duration sheetExit = Duration(milliseconds: 220);
  static const Duration sheetEnter = Duration(milliseconds: 280);
  static const Duration medium = Duration(milliseconds: 300);
  static const Duration searchDebounce = Duration(milliseconds: 350);
  static const Duration artwork = Duration(milliseconds: 360);
  static const Duration slow = Duration(milliseconds: 500);
  static const Duration prebufferDwell = Duration(milliseconds: 550);
  static const Duration spinner = Duration(milliseconds: 1100);
  static const Duration playerIdle = Duration(milliseconds: 2850);
  static const Duration errorMessage = Duration(milliseconds: 4000);
  static const Duration showcaseInterval = Duration(milliseconds: 8000);
}

/// Generated animation curves synced with Web.
abstract final class GeneratedDesignCurves {
  static const Curve enter = Cubic(0.2, 0, 0, 1);
  static const Curve exit = Cubic(0.4, 0, 1, 1);
}

/// Generated layout metrics synced with Web.
abstract final class GeneratedDesignLayout {
  static const double layoutContentAxis = 128;
  static const double layoutStillAxis = 120;
  static const double layoutFilmAxis = 110;
  static const double layoutMaxTextWidth = 720;
  static const double layoutMaxResultsWidth = 780;
  static const double layoutMaxDocumentWidth = 830;
  static const double layoutDialogMaxWidth = 492;
  static const double componentButtonMinHeight = 50;
  static const double componentButtonMinWidth = 116;
  static const double componentButtonIconSize = 22;
  static const double componentIconButtonSize = 48;
  static const double componentIconButtonIconSm = 20;
  static const double componentIconButtonIconMd = 24;
  static const double componentIconButtonIconXl = 48;
  static const double componentNavBarHeight = 60;
  static const double componentNavRailWidth = 60;
  static const double componentNavItemMinWidth = 108;
  static const double componentNavItemHeight = 48;
  static const double componentFocusHaloWidth = 2;
  static const double componentFocusRingWidth = 2;
  static const double componentFocusLiftScale = 1.03;
  static const double componentFocusPressScale = 0.98;
  static const double componentProgressTrackHeight = 4;
  static const double componentProviderLogoSize = 48;
}
