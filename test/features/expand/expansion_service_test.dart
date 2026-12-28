import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:quish_engine/quish_engine.dart';
import 'package:quishcheck/features/expand/expansion_service.dart';
import 'package:quishcheck/features/expand/models.dart';
import 'package:quishcheck/net/address_policy.dart';
import 'package:quishcheck/net/resolver.dart';
import 'package:quishcheck/net/safe_http_transport.dart';

final class _FakeResolver implements AddressResolver {
  _FakeResolver(this._handler);

  final Future<List<InternetAddress>> Function(String host) _handler;

  @override
  Future<List<InternetAddress>> lookup(String host) => _handler(host);
}

final class _FakeHttpTransport implements HttpTransport {
  _FakeHttpTransport(this._handler);

  final Future<HopResponse> Function(String method, Uri url, Duration timeout)
  _handler;
  final List<(String method, Uri url)> calls = [];

  @override
  Future<HopResponse> head(
    Uri url,
    InternetAddress pinned, {
    required Duration timeout,
    Future<void>? cancelSignal,
  }) {
    calls.add(('HEAD', url));
    return _handler('HEAD', url, timeout);
  }

  @override
  Future<HopResponse> getFirstByte(
    Uri url,
    InternetAddress pinned, {
    required Duration timeout,
    Future<void>? cancelSignal,
  }) {
    calls.add(('GET', url));
    return _handler('GET', url, timeout);
  }
}

final class _FakeStopwatch implements Stopwatch {
  _FakeStopwatch(this._elapsed);

  final Duration Function() _elapsed;
  var _running = false;

  @override
  Duration get elapsed => _elapsed();

  @override
  int get elapsedMicroseconds => elapsed.inMicroseconds;

  @override
  int get elapsedMilliseconds => elapsed.inMilliseconds;

  @override
  int get elapsedTicks => elapsed.inMicroseconds;

  @override
  int get frequency => 1000000;

  @override
  bool get isRunning => _running;

  @override
  void reset() {}

  @override
  void start() => _running = true;

  @override
  void stop() => _running = false;
}

void main() {
  const engine = QuishEngine();
  final baseTime = DateTime.utc(2026, 12, 28, 12, 0, 0);

  ExpansionService buildService({
    required HttpTransport transport,
    required AddressResolver resolver,
    DateTime Function()? now,
    Stopwatch Function()? stopwatch,
    Duration perHopTimeout = const Duration(seconds: 5),
    Duration totalTimeout = const Duration(seconds: 15),
  }) {
    final netClient = SafeNetClient(
      transport: transport,
      resolver: resolver,
      policy: const AddressPolicy.forTests(),
    );
    return ExpansionService(
      netClient: netClient,
      engine: engine,
      isEnabled: () => true,
      now: now ?? () => baseTime,
      stopwatch: stopwatch,
      perHopTimeout: perHopTimeout,
      totalTimeout: totalTimeout,
    );
  }

  group('ExpansionService', () {
    test('follows 3 redirects then completes', () async {
      final resolver = _FakeResolver(
        (_) async => [InternetAddress.loopbackIPv4],
      );
      final transport = _FakeHttpTransport((method, url, _) async {
        return switch (url.path) {
          '/start' => const HopResponse(
            statusCode: 302,
            location: 'https://hop1.test/one',
          ),
          '/one' => const HopResponse(statusCode: 301, location: '/two'),
          '/two' => const HopResponse(
            statusCode: 307,
            location: 'https://final.test/done',
          ),
          '/done' => const HopResponse(statusCode: 200),
          _ => const HopResponse(statusCode: 404),
        };
      });

      final service = buildService(transport: transport, resolver: resolver);
      final start = Uri.parse('https://start.test/start');
      final result = await service.expand(start, ConsentToken(start, baseTime));

      expect(result.stop, StopReason.completed);
      expect(result.hops, hasLength(4));
      expect(result.finalUrl, Uri.parse('https://final.test/done'));
      expect(result.finalReport, isNotNull);
    });

    test('stops at max hops', () async {
      final resolver = _FakeResolver(
        (_) async => [InternetAddress.loopbackIPv4],
      );
      final transport = _FakeHttpTransport((method, url, _) async {
        final next = url.path == '/a' ? 'https://b.test/b' : 'https://a.test/a';
        return HopResponse(statusCode: 302, location: next);
      });

      final service = buildService(transport: transport, resolver: resolver);
      final start = Uri.parse('https://a.test/a');
      final result = await service.expand(start, ConsentToken(start, baseTime));

      expect(result.stop, StopReason.maxHops);
      expect(result.hops, hasLength(6));
    });

    test('refuses redirect to 10.0.0.1 (blockedAddress)', () async {
      final resolver = _FakeResolver(
        (_) async => [InternetAddress.loopbackIPv4],
      );
      final transport = _FakeHttpTransport((method, url, _) async {
        return const HopResponse(
          statusCode: 302,
          location: 'http://10.0.0.1/admin',
        );
      });

      final service = buildService(transport: transport, resolver: resolver);
      final start = Uri.parse('https://start.test/start');
      final result = await service.expand(start, ConsentToken(start, baseTime));

      expect(result.stop, StopReason.blockedAddress);
      expect(result.hops, hasLength(2));
      expect(result.hops.last.status, isNull);
    });

    test('refuses when any resolved address blocked', () async {
      final resolver = _FakeResolver(
        (_) async => [
          InternetAddress.loopbackIPv4,
          InternetAddress('192.168.1.1'),
        ],
      );
      final transport = _FakeHttpTransport(
        (method, url, _) async => const HopResponse(statusCode: 200),
      );

      final service = buildService(transport: transport, resolver: resolver);
      final start = Uri.parse('https://multi.test/');
      final result = await service.expand(start, ConsentToken(start, baseTime));

      expect(result.stop, StopReason.blockedAddress);
      expect(transport.calls, isEmpty);
    });

    test('rebinding: second lookup returns private -> blocked', () async {
      var lookups = 0;
      final resolver = _FakeResolver((host) async {
        lookups++;
        if (lookups == 1) {
          return [InternetAddress.loopbackIPv4];
        }
        return [InternetAddress('10.0.0.5')];
      });
      final transport = _FakeHttpTransport(
        (method, url, _) async => const HopResponse(
          statusCode: 302,
          location: 'https://rebind.test/next',
        ),
      );

      final service = buildService(transport: transport, resolver: resolver);
      final start = Uri.parse('https://rebind.test/start');
      final result = await service.expand(start, ConsentToken(start, baseTime));

      expect(result.stop, StopReason.blockedAddress);
      expect(lookups, 2);
      expect(result.hops, hasLength(2));
    });

    test('refuses port 8080', () async {
      final resolver = _FakeResolver(
        (_) async => [InternetAddress.loopbackIPv4],
      );
      final transport = _FakeHttpTransport(
        (method, url, _) async => const HopResponse(statusCode: 200),
      );

      final service = buildService(transport: transport, resolver: resolver);
      final start = Uri.parse('https://start.test:8080/');
      final result = await service.expand(start, ConsentToken(start, baseTime));

      expect(result.stop, StopReason.blockedPort);
      expect(transport.calls, isEmpty);
    });

    test(
      'stops at upi:// location (nonHttpLocation) and analyses it',
      () async {
        final resolver = _FakeResolver(
          (_) async => [InternetAddress.loopbackIPv4],
        );
        final transport = _FakeHttpTransport((method, url, _) async {
          return const HopResponse(
            statusCode: 302,
            location: 'upi://pay?pa=merchant@bank&pn=Shop',
          );
        });

        final service = buildService(transport: transport, resolver: resolver);
        final start = Uri.parse('https://start.test/pay');
        final result = await service.expand(
          start,
          ConsentToken(start, baseTime),
        );

        expect(result.stop, StopReason.nonHttpLocation);
        expect(result.terminalNonHttp, 'upi://pay?pa=merchant@bank&pn=Shop');
        expect(result.finalReport, isNotNull);
        expect(result.finalReport!.kind, PayloadKind.upi);
      },
    );

    test('HEAD 405 falls back to ranged GET', () async {
      final resolver = _FakeResolver(
        (_) async => [InternetAddress.loopbackIPv4],
      );
      final transport = _FakeHttpTransport((method, url, _) async {
        if (method == 'HEAD') {
          return const HopResponse(statusCode: 405);
        }
        return const HopResponse(statusCode: 200);
      });

      final service = buildService(transport: transport, resolver: resolver);
      final start = Uri.parse('https://start.test/nohead');
      final result = await service.expand(start, ConsentToken(start, baseTime));

      expect(result.stop, StopReason.completed);
      expect(transport.calls.map((c) => c.$1).toList(), ['HEAD', 'GET']);
      expect(result.hops.single.status, 200);
    });

    test('per-hop timeout', () async {
      final resolver = _FakeResolver(
        (_) async => [InternetAddress.loopbackIPv4],
      );
      final transport = _FakeHttpTransport((method, url, timeout) async {
        throw TimeoutException('hop timed out', timeout);
      });

      final service = buildService(transport: transport, resolver: resolver);
      final start = Uri.parse('https://slow.test/');
      final result = await service.expand(start, ConsentToken(start, baseTime));

      expect(result.stop, StopReason.timeout);
    });

    test('total timeout', () async {
      var currentTime = baseTime;
      final resolver = _FakeResolver(
        (_) async => [InternetAddress.loopbackIPv4],
      );
      final transport = _FakeHttpTransport((method, url, timeout) async {
        currentTime = currentTime.add(const Duration(seconds: 8));
        return const HopResponse(
          statusCode: 302,
          location: 'https://next.test/step',
        );
      });

      final service = buildService(
        transport: transport,
        resolver: resolver,
        now: () => currentTime,
        stopwatch: () => _FakeStopwatch(() => currentTime.difference(baseTime)),
      );
      final start = Uri.parse('https://start.test/');
      final result = await service.expand(start, ConsentToken(start, baseTime));

      expect(result.stop, StopReason.timeout);
      expect(result.hops, hasLength(2));
    });

    test('every hop has an engine report', () async {
      final resolver = _FakeResolver(
        (_) async => [InternetAddress.loopbackIPv4],
      );
      final transport = _FakeHttpTransport((method, url, _) async {
        if (url.path == '/a') {
          return const HopResponse(
            statusCode: 302,
            location: 'http://10.0.0.1/b',
          );
        }
        return const HopResponse(statusCode: 200);
      });

      final service = buildService(transport: transport, resolver: resolver);
      final start = Uri.parse('https://start.test/a');
      final result = await service.expand(start, ConsentToken(start, baseTime));

      expect(result.hops, hasLength(2));
      for (final hop in result.hops) {
        expect(hop.report.input, hop.url.toString());
      }
    });
  });
}
