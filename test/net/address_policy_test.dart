import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:quishcheck/net/address_policy.dart';

void main() {
  const policy = AddressPolicy();

  group('AddressPolicy IPv4 blocked ranges', () {
    final ranges =
        <
          ({
            String range,
            String first,
            String middle,
            String last,
            String? before,
            String? after,
          })
        >[
          (
            range: '0.0.0.0/8',
            first: '0.0.0.0',
            middle: '0.128.0.1',
            last: '0.255.255.255',
            before: null,
            after: '1.0.0.0',
          ),
          (
            range: '10.0.0.0/8',
            first: '10.0.0.0',
            middle: '10.128.0.1',
            last: '10.255.255.255',
            before: '9.255.255.255',
            after: '11.0.0.0',
          ),
          (
            range: '100.64.0.0/10',
            first: '100.64.0.0',
            middle: '100.96.0.1',
            last: '100.127.255.255',
            before: '100.63.255.255',
            after: '100.128.0.0',
          ),
          (
            range: '127.0.0.0/8',
            first: '127.0.0.0',
            middle: '127.0.0.1',
            last: '127.255.255.255',
            before: '126.255.255.255',
            after: '128.0.0.0',
          ),
          (
            range: '169.254.0.0/16',
            first: '169.254.0.0',
            middle: '169.254.169.254',
            last: '169.254.255.255',
            before: '169.253.255.255',
            after: '169.255.0.0',
          ),
          (
            range: '172.16.0.0/12',
            first: '172.16.0.0',
            middle: '172.24.0.1',
            last: '172.31.255.255',
            before: '172.15.255.255',
            after: '172.32.0.0',
          ),
          (
            range: '192.0.0.0/24',
            first: '192.0.0.0',
            middle: '192.0.0.128',
            last: '192.0.0.255',
            before: '191.255.255.255',
            after: '192.0.1.0',
          ),
          (
            range: '192.0.2.0/24',
            first: '192.0.2.0',
            middle: '192.0.2.128',
            last: '192.0.2.255',
            before: '192.0.1.255',
            after: '192.0.3.0',
          ),
          (
            range: '192.88.99.0/24',
            first: '192.88.99.0',
            middle: '192.88.99.128',
            last: '192.88.99.255',
            before: '192.88.98.255',
            after: '192.88.100.0',
          ),
          (
            range: '192.168.0.0/16',
            first: '192.168.0.0',
            middle: '192.168.1.1',
            last: '192.168.255.255',
            before: '192.167.255.255',
            after: '192.169.0.0',
          ),
          (
            range: '198.18.0.0/15',
            first: '198.18.0.0',
            middle: '198.18.255.1',
            last: '198.19.255.255',
            before: '198.17.255.255',
            after: '198.20.0.0',
          ),
          (
            range: '198.51.100.0/24',
            first: '198.51.100.0',
            middle: '198.51.100.128',
            last: '198.51.100.255',
            before: '198.51.99.255',
            after: '198.51.101.0',
          ),
          (
            range: '203.0.113.0/24',
            first: '203.0.113.0',
            middle: '203.0.113.128',
            last: '203.0.113.255',
            before: '203.0.112.255',
            after: '203.0.114.0',
          ),
          (
            range: '224.0.0.0/4',
            first: '224.0.0.0',
            middle: '232.0.0.1',
            last: '239.255.255.255',
            before: '223.255.255.255',
            after: null,
          ),
          (
            range: '240.0.0.0/4',
            first: '240.0.0.0',
            middle: '248.0.0.1',
            last: '255.255.255.255',
            before: null,
            after: null,
          ),
        ];

    for (final entry in ranges) {
      test('blocks ${entry.range}', () {
        expect(policy.isBlocked(InternetAddress(entry.first)), isTrue);
        expect(policy.isBlocked(InternetAddress(entry.middle)), isTrue);
        expect(policy.isBlocked(InternetAddress(entry.last)), isTrue);
        if (entry.before != null) {
          expect(policy.isBlocked(InternetAddress(entry.before!)), isFalse);
        }
        if (entry.after != null) {
          expect(policy.isBlocked(InternetAddress(entry.after!)), isFalse);
        }
      });
    }
  });

  group('AddressPolicy IPv6 blocked ranges', () {
    final ranges =
        <
          ({
            String range,
            String first,
            String middle,
            String last,
            String? before,
            String? after,
          })
        >[
          (
            range: '::/128',
            first: '::',
            middle: '::',
            last: '::',
            before: null,
            after: null,
          ),
          (
            range: '::1/128',
            first: '::1',
            middle: '::1',
            last: '::1',
            before: null,
            after: null,
          ),
          (
            range: '100::/64',
            first: '100::',
            middle: '100::1',
            last: '100::ffff:ffff:ffff:ffff',
            before: null,
            after: null,
          ),
          (
            range: '64:ff9b:1::/48',
            first: '64:ff9b:1::',
            middle: '64:ff9b:1::1',
            last: '64:ff9b:1:ffff:ffff:ffff:ffff:ffff',
            before: null,
            after: null,
          ),
          (
            range: '2001::/32',
            first: '2001::',
            middle: '2001:0:8000::1',
            last: '2001:0:ffff:ffff:ffff:ffff:ffff:ffff',
            before: null,
            after: '2001:1::1',
          ),
          (
            range: '2001:2::/48',
            first: '2001:2::',
            middle: '2001:2::1',
            last: '2001:2:0:ffff:ffff:ffff:ffff:ffff',
            before: '2001:1:ffff:ffff:ffff:ffff:ffff:ffff',
            after: '2001:3::',
          ),
          (
            range: '2001:10::/28',
            first: '2001:10::',
            middle: '2001:18::1',
            last: '2001:1f:ffff:ffff:ffff:ffff:ffff:ffff',
            before: '2001:f:ffff:ffff:ffff:ffff:ffff:ffff',
            after: null,
          ),
          (
            range: '2001:20::/28',
            first: '2001:20::',
            middle: '2001:28::1',
            last: '2001:2f:ffff:ffff:ffff:ffff:ffff:ffff',
            before: null,
            after: '2001:30::',
          ),
          (
            range: '2001:db8::/32',
            first: '2001:db8::',
            middle: '2001:db8:8000::1',
            last: '2001:db8:ffff:ffff:ffff:ffff:ffff:ffff',
            before: '2001:db7:ffff:ffff:ffff:ffff:ffff:ffff',
            after: '2001:db9::',
          ),
          (
            range: '3fff::/20',
            first: '3fff::',
            middle: '3fff:800::1',
            last: '3fff:fff:ffff:ffff:ffff:ffff:ffff:ffff',
            before: '3ffe:ffff:ffff:ffff:ffff:ffff:ffff:ffff',
            after: null,
          ),
          (
            range: '5f00::/16',
            first: '5f00::',
            middle: '5f00:8000::1',
            last: '5f00:ffff:ffff:ffff:ffff:ffff:ffff:ffff',
            before: null,
            after: null,
          ),
          (
            range: 'fc00::/7',
            first: 'fc00::',
            middle: 'fd12:3456::1',
            last: 'fdff:ffff:ffff:ffff:ffff:ffff:ffff:ffff',
            before: null,
            after: null,
          ),
          (
            range: 'fe80::/10',
            first: 'fe80::',
            middle: 'fe90::1',
            last: 'febf:ffff:ffff:ffff:ffff:ffff:ffff:ffff',
            before: null,
            after: null,
          ),
          (
            range: 'fec0::/10',
            first: 'fec0::',
            middle: 'fed0::1',
            last: 'feff:ffff:ffff:ffff:ffff:ffff:ffff:ffff',
            before: null,
            after: null,
          ),
          (
            range: 'ff00::/8',
            first: 'ff00::',
            middle: 'ff02::1',
            last: 'ffff:ffff:ffff:ffff:ffff:ffff:ffff:ffff',
            before: null,
            after: null,
          ),
        ];

    for (final entry in ranges) {
      test('blocks ${entry.range}', () {
        expect(policy.isBlocked(InternetAddress(entry.first)), isTrue);
        expect(policy.isBlocked(InternetAddress(entry.middle)), isTrue);
        expect(policy.isBlocked(InternetAddress(entry.last)), isTrue);
        if (entry.before != null) {
          expect(policy.isBlocked(InternetAddress(entry.before!)), isFalse);
        }
        if (entry.after != null) {
          expect(policy.isBlocked(InternetAddress(entry.after!)), isFalse);
        }
      });
    }

    test('blocks IPv6 outside 2000::/3', () {
      expect(policy.isBlocked(InternetAddress('1000::1')), isTrue);
      expect(policy.isBlocked(InternetAddress('4000::1')), isTrue);
    });
  });

  test('allows 8.8.8.8 and 2606:4700::1111', () {
    expect(policy.isBlocked(InternetAddress('8.8.8.8')), isFalse);
    expect(policy.isBlocked(InternetAddress('2606:4700::1111')), isFalse);
  });

  test('unwraps mapped', () {
    expect(policy.isBlocked(InternetAddress('::ffff:10.0.0.1')), isTrue);
    expect(policy.isBlocked(InternetAddress('::ffff:127.0.0.1')), isTrue);
    expect(policy.isBlocked(InternetAddress('::ffff:169.254.169.254')), isTrue);
    expect(policy.isBlocked(InternetAddress('::ffff:8.8.8.8')), isFalse);
  });

  test('unwraps nat64', () {
    expect(policy.isBlocked(InternetAddress('64:ff9b::10.0.0.1')), isTrue);
    expect(
      policy.isBlocked(InternetAddress('64:ff9b::169.254.169.254')),
      isTrue,
    );
    expect(policy.isBlocked(InternetAddress('64:ff9b::8.8.8.8')), isFalse);
  });

  test('unwraps 6to4', () {
    // 2002:0a00:0001:: wraps 10.0.0.1
    expect(policy.isBlocked(InternetAddress('2002:0a00:0001::')), isTrue);
    // 2002:7f00:0001:: wraps 127.0.0.1
    expect(policy.isBlocked(InternetAddress('2002:7f00:0001::')), isTrue);
    // 2002:0808:0808:: wraps 8.8.8.8
    expect(policy.isBlocked(InternetAddress('2002:0808:0808::')), isFalse);
  });

  test('metadata ip blocked', () {
    expect(policy.isBlocked(InternetAddress('169.254.169.254')), isTrue);
  });

  test('blocks scoped addresses', () {
    expect(policy.isBlocked(InternetAddress('fe80::1%lo')), isTrue);
  });

  test('forTests allowLoopback opens only 127.0.0.0/8 and ::1', () {
    const testPolicy = AddressPolicy.forTests(allowLoopback: true);
    expect(testPolicy.isBlocked(InternetAddress('127.0.0.1')), isFalse);
    expect(testPolicy.isBlocked(InternetAddress('127.255.255.254')), isFalse);
    expect(testPolicy.isBlocked(InternetAddress('::1')), isFalse);
    expect(testPolicy.isBlocked(InternetAddress('::ffff:127.0.0.1')), isFalse);
    expect(testPolicy.isBlocked(InternetAddress('10.0.0.1')), isTrue);
    expect(testPolicy.isBlocked(InternetAddress('169.254.169.254')), isTrue);
    expect(testPolicy.isBlocked(InternetAddress('fc00::1')), isTrue);
  });

  test('nothing in lib/ calls AddressPolicy.forTests', () {
    final libDir = Directory('lib');
    expect(libDir.existsSync(), isTrue);
    for (final entity in libDir.listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      if (entity.path.endsWith('address_policy.dart')) continue;
      final content = entity.readAsStringSync();
      expect(
        content.contains('forTests'),
        isFalse,
        reason: '${entity.path} must not reference AddressPolicy.forTests',
      );
    }
  });
}
