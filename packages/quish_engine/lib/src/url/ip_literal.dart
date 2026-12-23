abstract final class IpLiteral {
  /// Parses dotted, single-integer decimal, octal, hex, short-form IPv4, or
  /// bracketed IPv6 literals, returning the canonical address string or `null`.
  static String? parse(String host) {
    if (host.isEmpty) return null;

    if (host.startsWith('[') && host.endsWith(']')) {
      return _parseIpv6(host.substring(1, host.length - 1));
    }

    return _parseIpv4(host);
  }

  /// Returns true if [label] looks like a numeric IPv4 component (decimal,
  /// octal, or `0x` hex). Used to reject malformed numeric-TLD hosts.
  static bool isNumericLabel(String label) => _parseIpv4Part(label) != null;

  static String? _parseIpv4(String host) {
    var trimmed = host;
    if (trimmed.endsWith('.') && trimmed.length > 1) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    if (trimmed.isEmpty) return null;

    final parts = trimmed.split('.');
    if (parts.length > 4) return null;

    final values = <int>[];
    for (final part in parts) {
      final value = _parseIpv4Part(part);
      if (value == null) return null;
      values.add(value);
    }

    for (var i = 0; i < values.length - 1; i++) {
      if (values[i] > 255) return null;
    }

    final maxLast = 1 << (8 * (5 - values.length));
    if (values.last >= maxLast) return null;

    var addr = values.last;
    for (var i = 0; i < values.length - 1; i++) {
      addr += values[i] << (8 * (3 - i));
    }

    final a = (addr >> 24) & 0xFF;
    final b = (addr >> 16) & 0xFF;
    final c = (addr >> 8) & 0xFF;
    final d = addr & 0xFF;
    return '$a.$b.$c.$d';
  }

  static int? _parseIpv4Part(String part) {
    if (part.isEmpty) return null;
    int radix = 10;
    var digits = part;
    if (part.length >= 2 &&
        part.codeUnitAt(0) == 0x30 &&
        (part.codeUnitAt(1) == 0x78 || part.codeUnitAt(1) == 0x58)) {
      radix = 16;
      digits = part.substring(2);
      if (digits.isEmpty) return null;
    } else if (part.length > 1 && part.codeUnitAt(0) == 0x30) {
      radix = 8;
      digits = part.substring(1);
    }

    var acc = 0;
    for (var i = 0; i < digits.length; i++) {
      final c = digits.codeUnitAt(i);
      final int digit;
      if (c >= 0x30 && c <= 0x39) {
        digit = c - 0x30;
      } else if (radix == 16 && c >= 0x41 && c <= 0x46) {
        digit = c - 0x41 + 10;
      } else if (radix == 16 && c >= 0x61 && c <= 0x66) {
        digit = c - 0x61 + 10;
      } else {
        return null;
      }
      if (digit >= radix) return null;
      acc = acc * radix + digit;
      if (acc > 0xFFFFFFFF) return null;
    }
    return acc;
  }

  static String? _parseIpv6(String inner) {
    if (inner.isEmpty || inner.contains('%')) return null;
    final List<int> bytes;
    try {
      bytes = Uri.parseIPv6Address(inner);
    } on FormatException {
      return null;
    }
    if (bytes.length != 16) return null;
    return _formatIpv6(bytes);
  }

  static String _formatIpv6(List<int> bytes) {
    final groups = List<int>.generate(
      8,
      (i) => (bytes[i * 2] << 8) | bytes[i * 2 + 1],
      growable: false,
    );

    // Find the longest run of consecutive zero groups (length >= 2, RFC 5952).
    var bestStart = -1;
    var bestLen = 0;
    var curStart = -1;
    var curLen = 0;
    for (var i = 0; i < 8; i++) {
      if (groups[i] == 0) {
        if (curStart == -1) {
          curStart = i;
          curLen = 1;
        } else {
          curLen++;
        }
        if (curLen > bestLen) {
          bestStart = curStart;
          bestLen = curLen;
        }
      } else {
        curStart = -1;
        curLen = 0;
      }
    }
    if (bestLen < 2) {
      bestStart = -1;
      bestLen = 0;
    }

    final out = StringBuffer();
    var i = 0;
    while (i < 8) {
      if (i == bestStart) {
        out.write('::');
        i += bestLen;
        continue;
      }
      if (i > 0 && i != bestStart + bestLen) {
        out.write(':');
      }
      out.write(groups[i].toRadixString(16));
      i++;
    }
    return out.toString();
  }
}
