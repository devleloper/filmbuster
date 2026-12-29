import 'dart:convert';

import 'app_config.dart';

/// Signed endpoint update payload for remote server URL changes.
class SignedEndpointManifest {
  const SignedEndpointManifest({
    required this.version,
    required this.endpoint,
    required this.issuedAt,
    required this.expiresAt,
    required this.signature,
  });

  final int version;
  final Uri endpoint;
  final DateTime issuedAt;
  final DateTime expiresAt;
  final String signature;

  /// Canonical payload string covered by [signature].
  String get canonicalPayload =>
      'v=$version|endpoint=$endpoint|issued=${issuedAt.toUtc().toIso8601String()}|expires=${expiresAt.toUtc().toIso8601String()}';
}

typedef EndpointSignatureVerifier =
    bool Function(String canonicalPayload, String signature);

/// Parses and verifies signed HTTPS endpoint manifests.
abstract final class EndpointConfigResolver {
  /// Returns the verified endpoint [Uri] if the manifest is newer than
  /// [currentVersion], unexpired, valid HTTPS, and passes [verifySignature].
  static Uri? verifyAndResolve({
    required String rawJson,
    required int currentVersion,
    required EndpointSignatureVerifier verifySignature,
    DateTime? now,
  }) {
    final Object? decoded;
    try {
      decoded = jsonDecode(rawJson);
    } on FormatException {
      return null;
    }
    if (decoded is! Map<String, Object?>) return null;

    final version = decoded['version'];
    final rawEndpoint = decoded['endpoint'];
    final rawIssued = decoded['issuedAt'];
    final rawExpires = decoded['expiresAt'];
    final signature = decoded['signature'];

    if (version is! int || version <= currentVersion) return null;
    if (rawEndpoint is! String ||
        rawIssued is! String ||
        rawExpires is! String ||
        signature is! String ||
        signature.trim().isEmpty) {
      return null;
    }

    final normalized = AppConfig.normalizeBaseUrl(
      rawEndpoint,
      production: true,
    );
    if (normalized == null) return null;
    final uri = Uri.tryParse(normalized);
    if (uri == null || !uri.isScheme('https') || uri.host.isEmpty) return null;

    final issuedAt = DateTime.tryParse(rawIssued)?.toUtc();
    final expiresAt = DateTime.tryParse(rawExpires)?.toUtc();
    if (issuedAt == null || expiresAt == null) return null;

    final clock = (now ?? DateTime.now()).toUtc();
    if (clock.isAfter(expiresAt) || expiresAt.isBefore(issuedAt)) return null;

    final manifest = SignedEndpointManifest(
      version: version,
      endpoint: uri,
      issuedAt: issuedAt,
      expiresAt: expiresAt,
      signature: signature.trim(),
    );

    if (!verifySignature(manifest.canonicalPayload, manifest.signature)) {
      return null;
    }
    return manifest.endpoint;
  }
}
