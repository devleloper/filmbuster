import 'package:flutter/painting.dart';

abstract final class AppRadius {
  static const double sm = 8;

  /// Rows and small panels.
  static const double control = 14;

  /// Posters on phones and cards inside panels.
  static const double card = 14;

  /// Posters and cards on wide windows.
  static const double cardLarge = 18;

  /// Sheets and dialogs.
  static const double sheet = 26;

  /// Film cards that carry a still.
  static const double panel = 22;
  static const double panelLarge = 28;
  static const double pill = 999;

  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius controlAll = BorderRadius.all(
    Radius.circular(control),
  );
  static const BorderRadius cardAll = BorderRadius.all(Radius.circular(card));
  static const BorderRadius cardLargeAll = BorderRadius.all(
    Radius.circular(cardLarge),
  );
  static const BorderRadius sheetAll = BorderRadius.all(Radius.circular(sheet));
  static const BorderRadius panelAll = BorderRadius.all(Radius.circular(panel));
  static const BorderRadius panelLargeAll = BorderRadius.all(
    Radius.circular(panelLarge),
  );
  static const BorderRadius pillAll = BorderRadius.all(Radius.circular(pill));

  static const BorderRadius sheetTop = BorderRadius.vertical(
    top: Radius.circular(sheet),
  );
}
