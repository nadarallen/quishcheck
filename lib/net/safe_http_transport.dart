import 'dart:async';
import 'dart:io';

import 'address_policy.dart';
import 'raw_secure_socket_adapter.dart';
import 'resolver.dart';

/// Response metadata from a single HTTP/HTTPS hop.
final class HopResponse {
  const HopResponse({
    required this.statusCode,
    this.location,
    this.invalidLocation = false,
  });

  final int statusCode;
  final String? location;
  final bool invalidLocation;
}

/// Low-level HTTP transport that connects only to a pre-vetted [InternetAddress].
abstract interface class HttpTransport {
  Future<HopResponse> head(
    Uri url,
    InternetAddress pinned, {
    required Duration timeout,
    Future<void>? cancelSignal,
  });

  Future<HopResponse> getFirstByte(
    Uri url,
    InternetAddress pinned, {
    required Duration timeout,
    Future<void>? cancelSignal,
  });
}

/// Thrown when an in-flight transport request is cancelled.
final class CancelledException implements Exception {
  const CancelledException();
}

/// Reason a single network hop was refused or failed.
enum NetStopReason {
  blockedAddress,
  blockedPort,
  blockedScheme,
  dnsError,
  tlsError,
  timeout,
  httpError,
  cancelled,
}

/// Plain-data result of vetting and requesting a single hop.
///
/// Keeps `dart:io` types confined to `lib/net/`.
final class NetHopResult {
  const NetHopResult({
    this.status,
    this.location,
    this.invalidLocation = false,
    this.address,
    this.error,
  });

  const NetHopResult.refused(NetStopReason reason)
    : status = null,
      location = null,
      invalidLocation = false,
      address = null,
      error = reason;

  final int? status;
  final String? location;
  final bool invalidLocation;
  final String? address;
  final NetStopReason? error;
}

/// [HttpTransport] implementation that pins connections to the vetted IP
/// address while preserving SNI and certificate verification for `url.host`.
final class SafeHttpTransport implements HttpTransport {
  SafeHttpTransport({
    this.connectTimeout = const Duration(seconds: 4),
    this.userAgent = 'quishcheck/1.0.0',
    this._securityContext,
  });

  final Duration connectTimeout;
  final String userAgent;
  final SecurityContext? _securityContext;

  @override
  Future<HopResponse> head(
    Uri url,
    InternetAddress pinned, {
    required Duration timeout,
    Future<void>? cancelSignal,
  }) {
    return _send(
      'HEAD',
      url,
      pinned,
      timeout: timeout,
      cancelSignal: cancelSignal,
    );
  }

  @override
  Future<HopResponse> getFirstByte(
    Uri url,
    InternetAddress pinned, {
    required Duration timeout,
    Future<void>? cancelSignal,
  }) {
    return _send(
      'GET',
      url,
      pinned,
      timeout: timeout,
      rangeZero: true,
      cancelSignal: cancelSignal,
    );
  }

  Future<HopResponse> _send(
    String method,
    Uri url,
    InternetAddress pinned, {
    required Duration timeout,
    bool rangeZero = false,
    Future<void>? cancelSignal,
  }) async {
    final client = HttpClient(context: _securityContext)
      ..autoUncompress = false
      ..connectionTimeout = connectTimeout
      ..findProxy = (_) => 'DIRECT';

    Socket? tcpSocket;
    RawSocket? rawTcpSocket;
    RawSecureSocketAdapter? secureAdapter;
    var aborted = false;

    void abortSockets() {
      if (aborted) return;
      aborted = true;
      tcpSocket?.destroy();
      rawTcpSocket?.close().ignore();
      secureAdapter?.destroy();
      client.close(force: true);
    }

    client.connectionFactory =
        (Uri target, String? proxyHost, int? proxyPort) async {
          final port = target.hasPort
              ? target.port
              : (target.scheme == 'https' ? 443 : 80);
          if (target.scheme == 'https') {
            final rawTask = await RawSocket.startConnect(pinned, port);
            if (aborted) {
              unawaited(
                rawTask.socket.then((s) => s.close().ignore(), onError: (_) {}),
              );
              rawTask.cancel();
              throw const SocketException('Aborted');
            }
            final secureFuture = rawTask.socket.then((raw) async {
              rawTcpSocket = raw;
              if (aborted) {
                raw.close().ignore();
                throw const SocketException('Aborted');
              }
              final secured = await RawSecureSocket.secure(
                raw,
                host: target.host,
                context: _securityContext,
              );
              final adapter = RawSecureSocketAdapter(secured);
              secureAdapter = adapter;
              if (aborted) {
                adapter.destroy();
                throw const SocketException('Aborted');
              }
              return adapter;
            });
            // Prevent unhandled async errors if abandoned on timeout/cancel.
            secureFuture.ignore();
            return ConnectionTask.fromSocket(secureFuture, () {
              abortSockets();
              rawTask.cancel();
            });
          }
          final tcpTask = await Socket.startConnect(pinned, port);
          if (aborted) {
            unawaited(tcpTask.socket.then((s) => s.destroy(), onError: (_) {}));
            tcpTask.cancel();
            throw const SocketException('Aborted');
          }
          tcpTask.socket.then((socket) {
            tcpSocket = socket;
            if (aborted) {
              socket.destroy();
            }
          }, onError: (_) {});
          return tcpTask;
        };

    try {
      final requestFuture = () async {
        final request = await client.openUrl(method, url);
        request.followRedirects = false;
        request.persistentConnection = false;
        request.headers.set(HttpHeaders.userAgentHeader, userAgent);
        request.headers.set(HttpHeaders.acceptHeader, '*/*');
        request.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');
        if (rangeZero) {
          request.headers.set(HttpHeaders.rangeHeader, 'bytes=0-0');
        }

        final response = await request.close();
        final locations = response.headers[HttpHeaders.locationHeader];
        String? location;
        var invalidLocation = false;
        if (locations != null && locations.isNotEmpty) {
          if (locations.length > 1 || locations.first.length > 4096) {
            invalidLocation = true;
          } else {
            location = locations.first;
          }
        }
        return HopResponse(
          statusCode: response.statusCode,
          location: location,
          invalidLocation: invalidLocation,
        );
      }();

      if (cancelSignal != null) {
        requestFuture.ignore();
        return await Future.any([
          requestFuture,
          cancelSignal.then<HopResponse>((_) {
            abortSockets();
            throw const CancelledException();
          }),
        ]).timeout(timeout);
      }

      return await requestFuture.timeout(timeout);
    } finally {
      // Destroy the socket immediately without reading the response body.
      abortSockets();
    }
  }
}

/// Vets a hop URL (scheme, port, host, DNS, address policy) and executes
/// `HEAD` with `GET Range: bytes=0-0` fallback on 405/501.
final class SafeNetClient {
  SafeNetClient({
    required this._transport,
    required this._resolver,
    this._policy = const AddressPolicy(),
  });

  final HttpTransport _transport;
  final AddressResolver _resolver;
  final AddressPolicy _policy;

  static final RegExp _allDigits = RegExp(r'^\d+$');
  static final RegExp _numericLabels = RegExp(r'^\d+(\.\d+)*$');
  static final RegExp _hexLabel = RegExp(
    r'(^|\.)0x[0-9a-f]+',
    caseSensitive: false,
  );

  Future<NetHopResult> fetchHop(
    Uri url, {
    required Duration hopTimeout,
    Future<void>? cancelSignal,
  }) async {
    if (url.scheme != 'http' && url.scheme != 'https') {
      return const NetHopResult.refused(NetStopReason.blockedScheme);
    }

    final port = url.hasPort ? url.port : (url.scheme == 'https' ? 443 : 80);
    if (port != 80 && port != 443) {
      return const NetHopResult.refused(NetStopReason.blockedPort);
    }

    final host = url.host;
    if (host.isEmpty || host.endsWith('.') || host.contains('%')) {
      return const NetHopResult.refused(NetStopReason.dnsError);
    }

    final stopwatch = Stopwatch()..start();
    final InternetAddress pinned;
    final literal = InternetAddress.tryParse(host);
    if (literal != null) {
      if (_policy.isBlocked(literal)) {
        return const NetHopResult.refused(NetStopReason.blockedAddress);
      }
      pinned = literal;
    } else {
      if (_allDigits.hasMatch(host) ||
          _numericLabels.hasMatch(host) ||
          _hexLabel.hasMatch(host)) {
        return const NetHopResult.refused(NetStopReason.dnsError);
      }

      final List<InternetAddress> addresses;
      try {
        final lookupFuture = _resolver.lookup(host);
        if (cancelSignal != null) {
          lookupFuture.ignore();
          addresses = await Future.any([
            lookupFuture,
            cancelSignal.then<List<InternetAddress>>((_) {
              throw const CancelledException();
            }),
          ]).timeout(hopTimeout);
        } else {
          addresses = await lookupFuture.timeout(hopTimeout);
        }
      } on CancelledException {
        return const NetHopResult.refused(NetStopReason.cancelled);
      } on TimeoutException {
        return const NetHopResult.refused(NetStopReason.timeout);
      } on SocketException {
        return const NetHopResult.refused(NetStopReason.dnsError);
      } catch (_) {
        return const NetHopResult.refused(NetStopReason.dnsError);
      }

      if (addresses.isEmpty) {
        return const NetHopResult.refused(NetStopReason.dnsError);
      }
      for (final addr in addresses) {
        if (_policy.isBlocked(addr)) {
          return const NetHopResult.refused(NetStopReason.blockedAddress);
        }
      }
      pinned = addresses.first;
    }

    // Strip userInfo and fragment before sending the request.
    final requestUri = Uri(
      scheme: url.scheme,
      host: url.host,
      port: port,
      path: url.path,
      query: url.hasQuery ? url.query : null,
    );

    final remaining = hopTimeout - stopwatch.elapsed;
    if (remaining <= Duration.zero) {
      return NetHopResult(
        address: pinned.address,
        error: NetStopReason.timeout,
      );
    }

    try {
      var response = await _transport.head(
        requestUri,
        pinned,
        timeout: remaining,
        cancelSignal: cancelSignal,
      );
      if (response.statusCode == 405 || response.statusCode == 501) {
        final getRemaining = hopTimeout - stopwatch.elapsed;
        if (getRemaining <= Duration.zero) {
          return NetHopResult(
            address: pinned.address,
            error: NetStopReason.timeout,
          );
        }
        response = await _transport.getFirstByte(
          requestUri,
          pinned,
          timeout: getRemaining,
          cancelSignal: cancelSignal,
        );
      }
      return NetHopResult(
        status: response.statusCode,
        location: response.location,
        invalidLocation: response.invalidLocation,
        address: pinned.address,
      );
    } on CancelledException {
      return NetHopResult(
        address: pinned.address,
        error: NetStopReason.cancelled,
      );
    } on TimeoutException {
      return NetHopResult(
        address: pinned.address,
        error: NetStopReason.timeout,
      );
    } on HandshakeException {
      return NetHopResult(
        address: pinned.address,
        error: NetStopReason.tlsError,
      );
    } on TlsException {
      return NetHopResult(
        address: pinned.address,
        error: NetStopReason.tlsError,
      );
    } catch (_) {
      return NetHopResult(
        address: pinned.address,
        error: NetStopReason.httpError,
      );
    }
  }
}
