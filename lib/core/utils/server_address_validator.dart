/// Result of validating a user-entered Filmbuster server address.
sealed class ServerAddressValidation {
  const ServerAddressValidation();
}

final class ServerAddressValid extends ServerAddressValidation {
  const ServerAddressValid(this.uri);

  final Uri uri;
}

final class ServerAddressInvalid extends ServerAddressValidation {
  const ServerAddressInvalid(this.message);

  final String message;
}

/// Validates and normalises server URLs for Cinema mode.
///
/// Plain `http://` is permitted only for private, loopback, or home-network
/// hosts; public hosts require `https://`.
abstract final class ServerAddressValidator {
  static const String emptyMessage = "Enter your server's address.";
  static const String malformedMessage =
      "This doesn't look like a web address. Example: https://media.home.arpa";
  static const String publicHttpMessage =
      'Use https for servers outside your home network.';
  static const String queryOrFragmentMessage =
      'Remove everything after ? or #.';

  static final _whitespace = RegExp(r'\s');
  static final _schemePrefix = RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*://');
  static final _asciiDigits = RegExp(r'^[0-9]+$');

  static ServerAddressValidation validate(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      return const ServerAddressInvalid(emptyMessage);
    }
    if (_whitespace.hasMatch(trimmed)) {
      return const ServerAddressInvalid(malformedMessage);
    }

    final candidate = _schemePrefix.hasMatch(trimmed)
        ? trimmed
        : 'https://$trimmed';
    final parsed = Uri.tryParse(candidate);
    if (parsed == null ||
        (!parsed.isScheme('http') && !parsed.isScheme('https')) ||
        parsed.host.isEmpty ||
        parsed.userInfo.isNotEmpty ||
        (parsed.hasPort && (parsed.port < 1 || parsed.port > 65535)) ||
        !_isPlausibleHost(parsed.host)) {
      return const ServerAddressInvalid(malformedMessage);
    }
    if (parsed.hasQuery || parsed.hasFragment) {
      return const ServerAddressInvalid(queryOrFragmentMessage);
    }
    if (parsed.isScheme('http') && !isPrivateNetworkHost(parsed.host)) {
      return const ServerAddressInvalid(publicHttpMessage);
    }

    // Keep reverse-proxy path prefixes while stripping a bare trailing slash.
    var path = parsed.path;
    while (path.length > 1 && path.endsWith('/')) {
      path = path.substring(0, path.length - 1);
    }
    if (path == '/') path = '';

    final normalized = Uri(
      scheme: parsed.scheme.toLowerCase(),
      host: parsed.host.toLowerCase(),
      port: parsed.hasPort ? parsed.port : null,
      path: path,
    );
    return ServerAddressValid(normalized);
  }

  /// Validates an already-parsed [uri], returning the normalized [Uri] when
  /// valid or `null` otherwise. Unlike [validate], [uri] must already carry an
  /// explicit `http` or `https` scheme with a host authority.
  static Uri? validateUri(Uri uri) {
    if ((!uri.isScheme('http') && !uri.isScheme('https')) ||
        !uri.hasAuthority) {
      return null;
    }
    return switch (validate(uri.toString())) {
      ServerAddressValid(uri: final normalized) => normalized,
      ServerAddressInvalid() => null,
    };
  }

  /// Whether [host] refers to loopback, RFC 1918, CGNAT/Tailscale, link-local,
  /// or local mDNS / home-network domains.
  static bool isPrivateNetworkHost(String host) {
    final lower = host.toLowerCase();
    if (lower == 'localhost' ||
        lower.endsWith('.local') ||
        lower.endsWith('.home.arpa') ||
        lower.endsWith('.lan') ||
        lower.endsWith('.internal') ||
        lower.endsWith('.ts.net')) {
      return true;
    }

    final ipv4 = _parseIpv4(lower);
    if (ipv4 != null) {
      return _isPrivateIpv4(ipv4[0], ipv4[1]);
    }

    if (lower.contains(':')) {
      final bytes = _parseIpv6(lower);
      if (bytes == null) return false;
      return _isPrivateIpv6(bytes);
    }

    return false;
  }

  static bool _isPrivateIpv4(int a, int b) {
    if (a == 10) return true; // 10.0.0.0/8
    if (a == 127) return true; // 127.0.0.0/8 loopback
    if (a == 169 && b == 254) return true; // 169.254.0.0/16 link-local
    if (a == 172 && b >= 16 && b <= 31) return true; // 172.16.0.0/12
    if (a == 192 && b == 168) return true; // 192.168.0.0/16
    if (a == 100 && b >= 64 && b <= 127) return true; // 100.64.0.0/10 CGNAT
    return false;
  }

  static bool _isPrivateIpv6(List<int> bytes) {
    // ::1 loopback
    var allZeroPrefix = true;
    for (var i = 0; i < 15; i++) {
      if (bytes[i] != 0) {
        allZeroPrefix = false;
        break;
      }
    }
    if (allZeroPrefix && bytes[15] == 1) return true;

    // fc00::/7 unique local addresses (fc00:: - fdff::)
    if ((bytes[0] & 0xfe) == 0xfc) return true;

    // fe80::/10 link-local addresses (fe80:: - febf::)
    if (bytes[0] == 0xfe && (bytes[1] & 0xc0) == 0x80) return true;

    // ::ffff:0:0/96 IPv4-mapped IPv6 addresses
    var isIpv4Mapped = bytes[10] == 0xff && bytes[11] == 0xff;
    if (isIpv4Mapped) {
      for (var i = 0; i < 10; i++) {
        if (bytes[i] != 0) {
          isIpv4Mapped = false;
          break;
        }
      }
    }
    if (isIpv4Mapped) {
      return _isPrivateIpv4(bytes[12], bytes[13]);
    }

    return false;
  }

  static bool _isPlausibleHost(String host) {
    if (host.startsWith('.') || host.endsWith('.')) return false;
    if (host.contains('..')) return false;
    final lower = host.toLowerCase();
    if (lower == 'localhost') return true;
    if (lower.contains(':')) {
      return _parseIpv6(lower) != null;
    }
    // Reject numeric-looking IPv4 hosts with leading zeros or out-of-range
    // octets (e.g. 010.8.8.8) so they cannot bypass private-IP checks.
    final parts = lower.split('.');
    if (parts.length == 4 && parts.every(_asciiDigits.hasMatch)) {
      return _parseIpv4(lower) != null;
    }
    return lower.contains('.');
  }

  static List<int>? _parseIpv4(String host) {
    final parts = host.split('.');
    if (parts.length != 4) return null;
    final octets = <int>[];
    for (final part in parts) {
      if (part.isEmpty || !_asciiDigits.hasMatch(part)) return null;
      if (part.length > 1 && part.startsWith('0')) return null;
      final value = int.tryParse(part);
      if (value == null || value < 0 || value > 255) return null;
      octets.add(value);
    }
    return octets;
  }

  static List<int>? _parseIpv6(String host) {
    final unwrapped = host.startsWith('[') && host.endsWith(']')
        ? host.substring(1, host.length - 1)
        : host;
    if (unwrapped.isEmpty) return null;
    try {
      final bytes = Uri.parseIPv6Address(unwrapped);
      return bytes.length == 16 ? bytes : null;
    } on FormatException {
      return null;
    }
  }
}
