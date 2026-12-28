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

final class _RecordingTransport implements HttpTransport {
  _RecordingTransport(this._handler);

  final Future<HopResponse> Function(
    String method,
    Uri url,
    InternetAddress pinned,
  )
  _handler;
  final List<(String method, Uri url, String pinned)> calls = [];

  @override
  Future<HopResponse> head(
    Uri url,
    InternetAddress pinned, {
    required Duration timeout,
    Future<void>? cancelSignal,
  }) {
    calls.add(('HEAD', url, pinned.address));
    return _handler('HEAD', url, pinned);
  }

  @override
  Future<HopResponse> getFirstByte(
    Uri url,
    InternetAddress pinned, {
    required Duration timeout,
    Future<void>? cancelSignal,
  }) {
    calls.add(('GET', url, pinned.address));
    return _handler('GET', url, pinned);
  }
}

void main() {
  const engine = QuishEngine();
  final baseTime = DateTime.utc(2026, 12, 28, 12, 0, 0);
  final publicIp = InternetAddress('93.184.216.34');

  ExpansionService buildService({
    required HttpTransport transport,
    required AddressResolver resolver,
  }) {
    return ExpansionService(
      netClient: SafeNetClient(
        transport: transport,
        resolver: resolver,
        policy: const AddressPolicy(),
      ),
      engine: engine,
      isEnabled: () => true,
      now: () => baseTime,
    );
  }

  test('AddressPolicy prefix tables have enough bytes for every prefix', () {
    expect(AddressPolicy.arePrefixTablesValid(), isTrue);
  });

  group('SSRF matrix', () {
    final blockedTargets = <({String label, String ip})>[
      // IPv4 blocked ranges
      (label: '0.0.0.0/8', ip: '0.0.0.1'),
      (label: '10.0.0.0/8', ip: '10.0.0.1'),
      (label: '100.64.0.0/10', ip: '100.64.0.1'),
      (label: '127.0.0.0/8', ip: '127.0.0.1'),
      (label: '169.254.0.0/16 metadata', ip: '169.254.169.254'),
      (label: '172.16.0.0/12', ip: '172.16.0.1'),
      (label: '192.0.0.0/24', ip: '192.0.0.1'),
      (label: '192.0.2.0/24', ip: '192.0.2.1'),
      (label: '192.88.99.0/24', ip: '192.88.99.1'),
      (label: '192.168.0.0/16', ip: '192.168.1.1'),
      (label: '198.18.0.0/15', ip: '198.18.0.1'),
      (label: '198.51.100.0/24', ip: '198.51.100.1'),
      (label: '203.0.113.0/24', ip: '203.0.113.1'),
      (label: '224.0.0.0/4', ip: '224.0.0.1'),
      (label: '240.0.0.0/4', ip: '240.0.0.1'),
      (label: '255.255.255.255/32', ip: '255.255.255.255'),
      // IPv6 blocked ranges
      (label: '::/128', ip: '::'),
      (label: '::1/128', ip: '::1'),
      (label: '100::/64', ip: '100::1'),
      (label: '2001::/32 Teredo', ip: '2001::1'),
      (label: '2001:db8::/32', ip: '2001:db8::1'),
      (label: 'fc00::/7', ip: 'fc00::1'),
      (label: 'fe80::/10', ip: 'fe80::1'),
      (label: 'fec0::/10', ip: 'fec0::1'),
      (label: 'ff00::/8', ip: 'ff02::1'),
      // IPv4-mapped (::ffff:0:0/96)
      (label: 'mapped loopback', ip: '::ffff:127.0.0.1'),
      (label: 'mapped metadata', ip: '::ffff:169.254.169.254'),
      (label: 'mapped private', ip: '::ffff:10.0.0.1'),
      // NAT64 (64:ff9b::/96)
      (label: 'nat64 loopback', ip: '64:ff9b::127.0.0.1'),
      (label: 'nat64 metadata', ip: '64:ff9b::169.254.169.254'),
      (label: 'nat64 private', ip: '64:ff9b::192.168.1.1'),
      // 6to4 (2002::/16)
      (label: '6to4 loopback', ip: '2002:7f00:0001::1'),
      (label: '6to4 metadata', ip: '2002:a9fe:a9fe::1'),
      (label: '6to4 private', ip: '2002:0a00:0001::1'),
    ];

    for (final entry in blockedTargets) {
      final blockedAddr = InternetAddress(entry.ip);
      final isV6 = blockedAddr.type == InternetAddressType.IPv6;
      final literalHost = isV6 ? '[${entry.ip}]' : entry.ip;

      test('${entry.label} (${entry.ip}): (a) start lookup refused', () async {
        final transport = _RecordingTransport(
          (_, _, _) async => const HopResponse(statusCode: 200),
        );
        final service = buildService(
          transport: transport,
          resolver: _FakeResolver((_) async => [blockedAddr]),
        );
        final start = Uri.parse('https://start.example/');
        final result = await service.expand(
          start,
          ConsentToken(start, baseTime),
        );

        expect(result.stop, StopReason.blockedAddress);
        expect(transport.calls, isEmpty);
      });

      test(
        '${entry.label} (${entry.ip}): (b) redirect lookup refused',
        () async {
          final transport = _RecordingTransport((_, url, _) async {
            if (url.host == 'start.example') {
              return const HopResponse(
                statusCode: 302,
                location: 'https://next.example/hop',
              );
            }
            return const HopResponse(statusCode: 200);
          });
          final service = buildService(
            transport: transport,
            resolver: _FakeResolver((host) async {
              if (host == 'start.example') return [publicIp];
              return [blockedAddr];
            }),
          );
          final start = Uri.parse('https://start.example/');
          final result = await service.expand(
            start,
            ConsentToken(start, baseTime),
          );

          expect(result.stop, StopReason.blockedAddress);
          expect(transport.calls.length, 1);
          expect(transport.calls.single.$2.host, 'start.example');
        },
      );

      test(
        '${entry.label} (${entry.ip}): (c) IP literal URL refused',
        () async {
          final transport = _RecordingTransport(
            (_, _, _) async => const HopResponse(statusCode: 200),
          );
          final service = buildService(
            transport: transport,
            resolver: _FakeResolver((_) async => [publicIp]),
          );
          final start = Uri.parse('http://$literalHost/');
          final result = await service.expand(
            start,
            ConsentToken(start, baseTime),
          );

          expect(result.stop, StopReason.blockedAddress);
          expect(transport.calls, isEmpty);
        },
      );

      test(
        '${entry.label} (${entry.ip}): (d) second of two lookup results refused',
        () async {
          final transport = _RecordingTransport(
            (_, _, _) async => const HopResponse(statusCode: 200),
          );
          final service = buildService(
            transport: transport,
            resolver: _FakeResolver((_) async => [publicIp, blockedAddr]),
          );
          final start = Uri.parse('https://dual.example/');
          final result = await service.expand(
            start,
            ConsentToken(start, baseTime),
          );

          expect(result.stop, StopReason.blockedAddress);
          expect(transport.calls, isEmpty);
        },
      );
    }
  });

  group('DNS rebinding and log safety', () {
    test('uses only first vetted address per hop and re-checks same host on later hop', () async {
      final secondPublicIp = InternetAddress('93.184.216.35');
      final privateIp = InternetAddress('10.0.0.5');
      var lookupCount = 0;

      final transport = _RecordingTransport((_, url, _) async {
        if (url.path == '/step1') {
          return const HopResponse(
            statusCode: 302,
            location: 'https://rebind.example/step2',
          );
        }
        return const HopResponse(statusCode: 200);
      });

      final service = buildService(
        transport: transport,
        resolver: _FakeResolver((host) async {
          lookupCount++;
          if (lookupCount == 1) {
            return [publicIp, secondPublicIp];
          }
          return [publicIp, privateIp];
        }),
      );

      final start = Uri.parse('https://rebind.example/step1');
      final result = await service.expand(start, ConsentToken(start, baseTime));

      expect(lookupCount, 2);
      expect(result.stop, StopReason.blockedAddress);
      expect(transport.calls.length, 1);
      expect(transport.calls.single.$3, publicIp.address);
    });

    test('ExpansionResult.toJson contains no raw exception text', () async {
      final transport = _RecordingTransport(
        (_, _, _) async =>
            throw const SocketException('secret-internal-detail'),
      );
      final service = buildService(
        transport: transport,
        resolver: _FakeResolver((_) async => [publicIp]),
      );

      final start = Uri.parse('https://err.example/');
      final result = await service.expand(start, ConsentToken(start, baseTime));

      final jsonText = result.toJson().toString();
      expect(result.stop, StopReason.httpError);
      expect(jsonText, isNot(contains('secret-internal-detail')));
      expect(jsonText, isNot(contains('SocketException')));
    });
  });
}
