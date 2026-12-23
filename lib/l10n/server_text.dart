import '../core/utils/server_address_validator.dart';
import '../domain/models/server_capabilities.dart';
import 'app_localizations.dart';

/// What the app says about the viewer's own server.
extension ServerText on AppLocalizations {
  String addressProblem(ServerAddressProblem problem) => switch (problem) {
    ServerAddressProblem.empty => serverAddressEmpty,
    ServerAddressProblem.malformed => serverAddressMalformed,
    ServerAddressProblem.publicHttp => serverAddressPublicHttp,
    ServerAddressProblem.queryOrFragment => serverAddressQuery,
  };

  /// The film sources that a server offers, in one line.
  String serverFeatures(ServerCapabilities capabilities) {
    final names = [
      if (capabilities.hasOpenMovies) serverFeatureOpenMovies,
      if (capabilities.hasPublicDomain) serverFeaturePublicDomain,
      if (capabilities.features.library) serverFeatureLibrary,
    ];
    return names.isEmpty ? serverFeatureCatalogue : names.join(' · ');
  }
}
