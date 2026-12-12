import 'package:flutter/widgets.dart';

import 'app_localizations.dart';
import 'app_localizations_en.dart';

export 'app_localizations.dart';

final AppLocalizations _fallbackLocalizations = AppLocalizationsEn();

extension AppLocalizationsX on BuildContext {
  /// Returns the active [AppLocalizations], falling back to English when a
  /// widget is pumped without localization delegates in an isolated test.
  AppLocalizations get l10n =>
      AppLocalizations.of(this) ?? _fallbackLocalizations;
}
