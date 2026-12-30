import 'package:dio/dio.dart';

import '../../core/network/dio_factory.dart';
import '../../domain/models/json_parsing.dart';
import '../../domain/models/server_capabilities.dart';
import '../../domain/repositories/cinema_repository.dart';

typedef ProbeDioFactory = Dio Function(String baseUrl);

/// Probes a candidate Filmbuster server (`/api/v1/healthz` then
/// `/api/v1/capabilities`) using a short-lived [Dio] client that never touches
/// the active DI scope.
class DioServerProber implements ServerProber {
  DioServerProber({ProbeDioFactory? dioFactory})
    : _dioFactory =
          dioFactory ??
          ((baseUrl) => DioFactory.create(baseUrl: baseUrl, maxRetries: 0));

  static const int _minMajor = 1;
  static const int _minMinor = 2;

  final ProbeDioFactory _dioFactory;

  @override
  Future<ServerProbeResult> probe(
    Uri baseUrl, {
    void Function(ServerProbeStep step, bool done)? onStep,
    ProbeCancellation? cancellation,
  }) async {
    if (cancellation?.isCancelled ?? false) {
      return const ServerProbeFailure(kind: ServerProbeErrorKind.cancelled);
    }

    final dio = _dioFactory(baseUrl.toString());
    final cancelToken = CancelToken();
    void onCancel() {
      if (!cancelToken.isCancelled) cancelToken.cancel('User cancelled');
    }

    cancellation?.addListener(onCancel);

    try {
      onStep?.call(ServerProbeStep.health, false);
      // Fire both probes concurrently to cut startup latency by one full RTT
      // while still validating /healthz before exposing /capabilities.
      final healthFuture = dio.get<dynamic>(
        '/api/v1/healthz',
        cancelToken: cancelToken,
      );
      final capabilitiesFuture = dio.get<dynamic>(
        '/api/v1/capabilities',
        cancelToken: cancelToken,
      );
      capabilitiesFuture.ignore();

      final healthResponse = await healthFuture;
      final health = parseJsonObject(healthResponse.data);
      final service = health['service'];
      final status = health['status'];
      final version = health['version'];
      if (service != 'filmbuster-api' ||
          status != 'healthy' ||
          version is! String ||
          version.trim().isEmpty) {
        return const ServerProbeFailure(
          kind: ServerProbeErrorKind.wrongService,
        );
      }
      if (!_isVersionAtLeast(version, _minMajor, _minMinor)) {
        return ServerProbeFailure(
          kind: ServerProbeErrorKind.versionTooOld,
          reportedVersion: version,
        );
      }
      onStep?.call(ServerProbeStep.health, true);

      if (cancellation?.isCancelled ?? false) {
        return const ServerProbeFailure(kind: ServerProbeErrorKind.cancelled);
      }

      onStep?.call(ServerProbeStep.capabilities, false);
      final capabilitiesResponse = await capabilitiesFuture;
      final capabilities = ServerCapabilities.fromJson(
        parseJsonObject(capabilitiesResponse.data),
      );
      onStep?.call(ServerProbeStep.capabilities, true);

      return ServerProbeSuccess(
        normalizedUri: baseUrl,
        serverVersion: version,
        capabilities: capabilities,
      );
    } on DioException catch (error) {
      return _classifyDioError(error);
    } on FormatException {
      return const ServerProbeFailure(kind: ServerProbeErrorKind.wrongService);
    } on TypeError {
      return const ServerProbeFailure(kind: ServerProbeErrorKind.wrongService);
    } finally {
      cancellation?.removeListener(onCancel);
      dio.close(force: true);
    }
  }

  static ServerProbeFailure _classifyDioError(DioException error) {
    if (error.type == DioExceptionType.cancel) {
      return const ServerProbeFailure(kind: ServerProbeErrorKind.cancelled);
    }
    if (error.type == DioExceptionType.badCertificate) {
      return const ServerProbeFailure(kind: ServerProbeErrorKind.tlsUntrusted);
    }

    final status = error.response?.statusCode;
    if (status == 403) {
      return const ServerProbeFailure(kind: ServerProbeErrorKind.refusedDevice);
    }
    if (status == 404 || status == 405) {
      return const ServerProbeFailure(kind: ServerProbeErrorKind.wrongService);
    }

    final raw = '${error.message ?? ''} ${error.error ?? ''}'.toLowerCase();
    if (raw.contains('cleartext') ||
        raw.contains('app transport security') ||
        raw.contains('nsapptransportsecurity')) {
      return const ServerProbeFailure(
        kind: ServerProbeErrorKind.plainHttpBlocked,
      );
    }
    if (raw.contains('local network') ||
        raw.contains('operation not permitted') ||
        raw.contains('eperm')) {
      return const ServerProbeFailure(
        kind: ServerProbeErrorKind.localNetworkDenied,
      );
    }
    if (raw.contains('network is unreachable') || raw.contains('enetunreach')) {
      return const ServerProbeFailure(kind: ServerProbeErrorKind.offline);
    }
    if (status != null && status >= 200) {
      return const ServerProbeFailure(kind: ServerProbeErrorKind.wrongService);
    }
    return const ServerProbeFailure(kind: ServerProbeErrorKind.unreachable);
  }

  static bool _isVersionAtLeast(String version, int minMajor, int minMinor) {
    final core = version.trim().split(RegExp(r'[-+]')).first;
    final parts = core.split('.');
    if (parts.length < 2) return false;
    final major = int.tryParse(parts[0]);
    final minor = int.tryParse(parts[1]);
    if (major == null || minor == null) return false;
    if (major != minMajor) return major > minMajor;
    return minor >= minMinor;
  }
}
