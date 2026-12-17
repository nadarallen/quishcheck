import 'punycode.dart';

final class IdnaResult {
  const IdnaResult({
    required this.unicodeHost,
    required this.hasPunycode,
    required this.hasUndecodable,
    required this.punycodeLabels,
  });

  final String unicodeHost;
  final bool hasPunycode;
  final bool hasUndecodable;
  final List<String> punycodeLabels;
}

abstract final class Idna {
  static String asciiLower(String s) {
    var changed = false;
    final units = s.codeUnits;
    for (var i = 0; i < units.length; i++) {
      final c = units[i];
      if (c >= 0x41 && c <= 0x5A) {
        changed = true;
        break;
      }
    }
    if (!changed) return s;

    final out = StringBuffer();
    for (var i = 0; i < units.length; i++) {
      final c = units[i];
      out.writeCharCode(c >= 0x41 && c <= 0x5A ? c + 32 : c);
    }
    return out.toString();
  }

  static IdnaResult decodeHost(String host) {
    if (host.isEmpty) {
      return const IdnaResult(
        unicodeHost: '',
        hasPunycode: false,
        hasUndecodable: false,
        punycodeLabels: [],
      );
    }

    final labels = host.split('.');
    final decodedLabels = <String>[];
    final punycodeLabels = <String>[];
    var hasPunycode = false;
    var hasUndecodable = false;

    for (final rawLabel in labels) {
      final lower = asciiLower(rawLabel);
      if (lower.startsWith('xn--')) {
        hasPunycode = true;
        punycodeLabels.add(lower);
        final rest = lower.substring(4);
        if (rest.isEmpty) {
          hasUndecodable = true;
          decodedLabels.add(lower);
          continue;
        }
        try {
          final decoded = asciiLower(Punycode.decode(rest));
          if (decoded.isEmpty || decoded.contains('.')) {
            hasUndecodable = true;
            decodedLabels.add(lower);
          } else {
            decodedLabels.add(decoded);
          }
        } on PunycodeException {
          hasUndecodable = true;
          decodedLabels.add(lower);
        }
      } else {
        decodedLabels.add(lower);
      }
    }

    return IdnaResult(
      unicodeHost: decodedLabels.join('.'),
      hasPunycode: hasPunycode,
      hasUndecodable: hasUndecodable,
      punycodeLabels: punycodeLabels,
    );
  }

  static String toUnicode(String host) => decodeHost(host).unicodeHost;

  static String toAscii(String host) {
    if (host.isEmpty) return '';
    final labels = host.split('.');
    final out = <String>[];
    for (final rawLabel in labels) {
      final lower = asciiLower(rawLabel);
      if (_isAscii(lower)) {
        out.add(lower);
      } else {
        try {
          out.add('xn--${Punycode.encode(lower)}');
        } on PunycodeException {
          out.add(lower);
        }
      }
    }
    return out.join('.');
  }

  static bool _isAscii(String s) {
    for (var i = 0; i < s.length; i++) {
      if (s.codeUnitAt(i) > 0x7F) return false;
    }
    return true;
  }
}
