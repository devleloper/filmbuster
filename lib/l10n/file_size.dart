import 'app_localizations.dart';

extension FileSizeText on AppLocalizations {
  /// [bytes] in decimal units, as shops and file managers count them.
  String fileSize(int bytes) {
    final megabytes = bytes / 1e6;
    return megabytes.round() < 1000
        ? fileSizeMegabytes(megabytes.round())
        : fileSizeGigabytes(megabytes / 1000);
  }
}
