import 'dart:io';

import 'package:flutter/foundation.dart' show visibleForTesting;

/// Evaluates whether a resolved [InternetAddress] is safe to connect to.
///
/// Refuses loopback, private, link-local, metadata, multicast, reserved, and
/// non-global IPv6 addresses, as well as IPv4-embedded IPv6 forms whose
/// unwrapped IPv4 address is blocked.
class AddressPolicy {
  const AddressPolicy() : _allowLoopback = false;

  /// Test-only constructor that permits `127.0.0.0/8` and `::1/128` for
  /// loopback integration tests.
  @visibleForTesting
  const AddressPolicy.forTests({this._allowLoopback = true});

  final bool _allowLoopback;

  /// Returns `true` if [address] must be refused.
  bool isBlocked(InternetAddress address) {
    // Reject any scoped/zoned address (e.g. fe80::1%eth0).
    if (address.address.contains('%')) {
      return true;
    }

    final raw = address.rawAddress;
    if (address.type == InternetAddressType.IPv4) {
      if (raw.length != 4) return true;
      return _isBlockedV4(raw);
    }
    if (address.type == InternetAddressType.IPv6) {
      if (raw.length != 16) return true;
      return _isBlockedV6(raw);
    }

    // Unknown address type.
    return true;
  }

  bool _isBlockedV4(List<int> addr) {
    if (_allowLoopback && _matchesPrefix(addr, _v4Loopback)) {
      return false;
    }
    for (final prefix in _v4Blocked) {
      if (_matchesPrefix(addr, prefix)) {
        return true;
      }
    }
    return false;
  }

  bool _isBlockedV6(List<int> addr) {
    if (_allowLoopback && _matchesPrefix(addr, _v6Loopback)) {
      return false;
    }

    // Unwrap IPv4-embedded IPv6 forms and check the inner IPv4 address.
    if (_matchesPrefix(addr, _v6Mapped) || _matchesPrefix(addr, _v6Nat64)) {
      return _isBlockedV4(addr.sublist(12, 16));
    }
    if (_matchesPrefix(addr, _v6To4)) {
      return _isBlockedV4(addr.sublist(2, 6));
    }

    // Stricter than the contract: block any IPv6 outside 2000::/3 that is not
    // one of the unwrapped forms above.
    if (!_matchesPrefix(addr, _v6GlobalUnicast)) {
      return true;
    }

    for (final prefix in _v6Blocked) {
      if (_matchesPrefix(addr, prefix)) {
        return true;
      }
    }
    return false;
  }

  static bool arePrefixTablesValid() {
    for (final p in [
      _v4Loopback,
      _v6Loopback,
      _v6Mapped,
      _v6Nat64,
      _v6To4,
      _v6GlobalUnicast,
      ..._v4Blocked,
      ..._v6Blocked,
    ]) {
      if (p.bytes.length * 8 < p.bits) return false;
    }
    return true;
  }

  static bool _matchesPrefix(List<int> addr, _Prefix prefix) {
    final fullBytes = prefix.bits ~/ 8;
    for (var i = 0; i < fullBytes; i++) {
      if (addr[i] != prefix.bytes[i]) return false;
    }
    final remBits = prefix.bits % 8;
    if (remBits != 0) {
      final mask = (0xFF << (8 - remBits)) & 0xFF;
      if ((addr[fullBytes] & mask) != (prefix.bytes[fullBytes] & mask)) {
        return false;
      }
    }
    return true;
  }

  static const _v4Loopback = _Prefix([127], 8);
  static const _v6Loopback = _Prefix([
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    1,
  ], 128);

  static const _v6Mapped = _Prefix([
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0xFF,
    0xFF,
  ], 96);
  static const _v6Nat64 = _Prefix([
    0x00,
    0x64,
    0xFF,
    0x9B,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
  ], 96);
  static const _v6To4 = _Prefix([0x20, 0x02], 16);
  static const _v6GlobalUnicast = _Prefix([0x20], 3);

  static const List<_Prefix> _v4Blocked = [
    _Prefix([0], 8), // 0.0.0.0/8
    _Prefix([10], 8), // 10.0.0.0/8
    _Prefix([100, 64], 10), // 100.64.0.0/10
    _Prefix([127], 8), // 127.0.0.0/8
    _Prefix([169, 254], 16), // 169.254.0.0/16 (includes 169.254.169.254)
    _Prefix([172, 16], 12), // 172.16.0.0/12
    _Prefix([192, 0, 0], 24), // 192.0.0.0/24
    _Prefix([192, 0, 2], 24), // 192.0.2.0/24
    _Prefix([192, 88, 99], 24), // 192.88.99.0/24
    _Prefix([192, 168], 16), // 192.168.0.0/16
    _Prefix([198, 18], 15), // 198.18.0.0/15
    _Prefix([198, 51, 100], 24), // 198.51.100.0/24
    _Prefix([203, 0, 113], 24), // 203.0.113.0/24
    _Prefix([224], 4), // 224.0.0.0/4
    _Prefix([240], 4), // 240.0.0.0/4 (includes 255.255.255.255/32)
  ];

  static const List<_Prefix> _v6Blocked = [
    _Prefix([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], 96), // ::/96 (stricter)
    _Prefix([0x01, 0x00, 0, 0, 0, 0, 0, 0], 64), // 100::/64
    _Prefix([
      0x00,
      0x64,
      0xFF,
      0x9B,
      0x00,
      0x01,
    ], 48), // 64:ff9b:1::/48 (stricter)
    _Prefix([0x20, 0x01, 0x00, 0x00], 32), // 2001::/32 (Teredo)
    _Prefix([0x20, 0x01, 0x00, 0x02, 0x00, 0x00], 48), // 2001:2::/48 (stricter)
    _Prefix([0x20, 0x01, 0x00, 0x10], 28), // 2001:10::/28 (stricter)
    _Prefix([0x20, 0x01, 0x00, 0x20], 28), // 2001:20::/28 (stricter)
    _Prefix([0x20, 0x01, 0x0D, 0xB8], 32), // 2001:db8::/32
    _Prefix([0x3F, 0xFF, 0x00], 20), // 3fff::/20 (stricter)
    _Prefix([0x5F, 0x00], 16), // 5f00::/16 (stricter)
    _Prefix([0xFC], 7), // fc00::/7
    _Prefix([0xFE, 0x80], 10), // fe80::/10
    _Prefix([0xFE, 0xC0], 10), // fec0::/10
    _Prefix([0xFF], 8), // ff00::/8
  ];
}

class _Prefix {
  const _Prefix(this.bytes, this.bits);

  final List<int> bytes;
  final int bits;
}
