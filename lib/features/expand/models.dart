import 'dart:async';

import 'package:quish_engine/quish_engine.dart';

/// Why redirect expansion stopped.
enum StopReason {
  completed,
  maxHops,
  blockedAddress,
  blockedPort,
  blockedScheme,
  dnsError,
  tlsError,
  timeout,
  httpError,
  cancelled,
  nonHttpLocation,
}

/// A single hop in an expansion chain (hop 0 is the start URL).
final class Hop {
  const Hop({
    required this.url,
    required this.status,
    required this.address,
    required this.elapsedMs,
    required this.report,
  });

  final Uri url;
  final int? status;
  final String? address;
  final int elapsedMs;
  final CheckReport report;

  Map<String, Object?> toJson() => {
    'url': url.toString(),
    'status': status,
    'address': address,
    'elapsedMs': elapsedMs,
    'verdict': report.verdict.name,
    'score': report.score,
  };
}

/// Result of expanding a URL's redirect chain.
final class ExpansionResult {
  const ExpansionResult({
    required this.hops,
    required this.finalUrl,
    this.terminalNonHttp,
    required this.stop,
    required this.finalReport,
  });

  final List<Hop> hops;
  final Uri? finalUrl;
  final String? terminalNonHttp;
  final StopReason stop;
  final CheckReport? finalReport;

  Map<String, Object?> toJson() => {
    'hops': hops.map((h) => h.toJson()).toList(),
    'finalUrl': finalUrl?.toString(),
    'terminalNonHttp': terminalNonHttp,
    'stop': stop.name,
    'finalVerdict': finalReport?.verdict.name,
    'finalScore': finalReport?.score,
  };
}

/// Thrown when expansion is disabled in settings or the consent token is invalid.
final class ExpansionDisabled implements Exception {
  const ExpansionDisabled();
}

/// Single-use, 60-second consent token bound to a specific start URL.
final class ConsentToken {
  ConsentToken(this.url, this.issuedAt);

  final Uri url;
  final DateTime issuedAt;
  bool _used = false;

  static const Duration ttl = Duration(seconds: 60);

  /// Consumes this token if it has not been used, has not expired at [now],
  /// and matches [targetUrl]. Always marks the token as used.
  bool consume(Uri targetUrl, DateTime now) {
    final wasUsed = _used;
    _used = true;
    if (wasUsed) return false;
    if (targetUrl != url) return false;
    final age = now.difference(issuedAt);
    if (age.isNegative || age > ttl) return false;
    return true;
  }
}

/// Cooperative cancellation token for an in-flight expansion.
final class CancelToken {
  final Completer<void> _completer = Completer<void>();

  bool get isCancelled => _completer.isCompleted;

  Future<void> get whenCancelled => _completer.future;

  void cancel() {
    if (!_completer.isCompleted) {
      _completer.complete();
    }
  }
}
