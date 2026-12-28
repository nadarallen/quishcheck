import 'package:quish_engine/quish_engine.dart';

import '../../net/safe_http_transport.dart';
import 'models.dart';

/// Expands HTTP/HTTPS redirect chains up to 5 hops with strict SSRF and
/// timeout bounds.
final class ExpansionService {
  ExpansionService({
    required this._netClient,
    required this._engine,
    required this._isEnabled,
    DateTime Function()? now,
    Stopwatch Function()? stopwatch,
    this.perHopTimeout = const Duration(seconds: 5),
    this.totalTimeout = const Duration(seconds: 15),
    this.maxRedirects = 5,
  }) : _now = now ?? DateTime.now,
       _stopwatch = stopwatch ?? (() => Stopwatch());

  final SafeNetClient _netClient;
  final QuishEngine _engine;
  final bool Function() _isEnabled;
  final DateTime Function() _now;
  final Stopwatch Function() _stopwatch;
  final Duration perHopTimeout;
  final Duration totalTimeout;
  final int maxRedirects;

  static const Set<int> _redirectStatuses = {301, 302, 303, 307, 308};

  /// Throws [ExpansionDisabled] if expansion is disabled or [token] is
  /// invalid, expired, already used, or bound to a different URL.
  Future<ExpansionResult> expand(
    Uri start,
    ConsentToken token, {
    CancelToken? cancel,
  }) async {
    final validToken = token.consume(start, _now());
    if (!_isEnabled() || !validToken) {
      throw const ExpansionDisabled();
    }

    final totalWatch = _stopwatch()..start();
    final hops = <Hop>[];
    var currentUrl = start;
    Uri? lastHttpUrl;

    while (true) {
      if (cancel?.isCancelled ?? false) {
        return ExpansionResult(
          hops: List.unmodifiable(hops),
          finalUrl: lastHttpUrl,
          stop: StopReason.cancelled,
          finalReport: hops.isEmpty ? null : hops.last.report,
        );
      }

      final remainingTotal = totalTimeout - totalWatch.elapsed;
      if (remainingTotal <= Duration.zero) {
        return ExpansionResult(
          hops: List.unmodifiable(hops),
          finalUrl: lastHttpUrl,
          stop: StopReason.timeout,
          finalReport: hops.isEmpty ? null : hops.last.report,
        );
      }

      final hopTimeout = perHopTimeout < remainingTotal
          ? perHopTimeout
          : remainingTotal;
      final hopStartMs = totalWatch.elapsedMilliseconds;
      final hopReport = _engine.analyze(currentUrl.toString());
      final netResult = await _netClient.fetchHop(
        currentUrl,
        hopTimeout: hopTimeout,
        cancelSignal: cancel?.whenCancelled,
      );
      final hopElapsedMs = totalWatch.elapsedMilliseconds - hopStartMs;

      hops.add(
        Hop(
          url: currentUrl,
          status: netResult.status,
          address: netResult.address,
          elapsedMs: hopElapsedMs < 0 ? 0 : hopElapsedMs,
          report: hopReport,
        ),
      );

      if (cancel?.isCancelled ?? false) {
        return ExpansionResult(
          hops: List.unmodifiable(hops),
          finalUrl: lastHttpUrl,
          stop: StopReason.cancelled,
          finalReport: hopReport,
        );
      }

      if (netResult.error != null) {
        return ExpansionResult(
          hops: List.unmodifiable(hops),
          finalUrl: lastHttpUrl,
          stop: _mapError(netResult.error!),
          finalReport: hopReport,
        );
      }

      lastHttpUrl = currentUrl;
      final status = netResult.status;
      if (status == null || !_redirectStatuses.contains(status)) {
        return ExpansionResult(
          hops: List.unmodifiable(hops),
          finalUrl: lastHttpUrl,
          stop: StopReason.completed,
          finalReport: hopReport,
        );
      }

      if (netResult.invalidLocation ||
          netResult.location == null ||
          netResult.location!.isEmpty) {
        return ExpansionResult(
          hops: List.unmodifiable(hops),
          finalUrl: lastHttpUrl,
          stop: StopReason.httpError,
          finalReport: hopReport,
        );
      }

      final parsedLocation = Uri.tryParse(netResult.location!);
      if (parsedLocation == null) {
        return ExpansionResult(
          hops: List.unmodifiable(hops),
          finalUrl: lastHttpUrl,
          stop: StopReason.httpError,
          finalReport: hopReport,
        );
      }

      final nextUrl = currentUrl.resolveUri(parsedLocation);
      if (nextUrl.scheme != 'http' && nextUrl.scheme != 'https') {
        final terminalReport = _engine.analyze(nextUrl.toString());
        return ExpansionResult(
          hops: List.unmodifiable(hops),
          finalUrl: lastHttpUrl,
          terminalNonHttp: nextUrl.toString(),
          stop: StopReason.nonHttpLocation,
          finalReport: terminalReport,
        );
      }

      // hops.length includes hop 0, so > maxRedirects means we already made
      // maxRedirects + 1 requests (6 requests for maxRedirects == 5).
      if (hops.length > maxRedirects) {
        return ExpansionResult(
          hops: List.unmodifiable(hops),
          finalUrl: lastHttpUrl,
          stop: StopReason.maxHops,
          finalReport: hopReport,
        );
      }

      currentUrl = nextUrl;
    }
  }

  static StopReason _mapError(NetStopReason reason) {
    return switch (reason) {
      NetStopReason.blockedAddress => StopReason.blockedAddress,
      NetStopReason.blockedPort => StopReason.blockedPort,
      NetStopReason.blockedScheme => StopReason.blockedScheme,
      NetStopReason.dnsError => StopReason.dnsError,
      NetStopReason.tlsError => StopReason.tlsError,
      NetStopReason.timeout => StopReason.timeout,
      NetStopReason.httpError => StopReason.httpError,
      NetStopReason.cancelled => StopReason.cancelled,
    };
  }
}
