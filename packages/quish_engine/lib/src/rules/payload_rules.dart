import '../idna/idna.dart';
import '../model/report.dart';
import 'catalog.dart';
import 'rule.dart';

final List<Rule> payloadRules = List<Rule>.unmodifiable(<Rule>[
  const _PayDeeplinkRule(),
  const _TxtSmsPrefilledRule(),
  const _TxtTelRule(),
  const _TxtWifiOpenRule(),
  const _TxtEmailRule(),
  const _TxtPlainRule(),
]);

({String? scheme, String? package}) parseIntentParams(String input) {
  final lower = Idna.asciiLower(input);
  final marker = lower.indexOf('#intent;');
  if (marker == -1) return (scheme: null, package: null);
  final endMarker = lower.indexOf(';end', marker);
  final body = endMarker == -1
      ? input.substring(marker + 8)
      : input.substring(marker + 8, endMarker);
  String? scheme;
  String? package;
  for (final part in body.split(';')) {
    final lowerPart = Idna.asciiLower(part);
    if (lowerPart.startsWith('scheme=')) {
      final v = part.substring(7).trim();
      if (v.isNotEmpty) scheme = v;
    } else if (lowerPart.startsWith('package=')) {
      final v = part.substring(8).trim();
      if (v.isNotEmpty) package = v;
    }
  }
  return (scheme: scheme, package: package);
}

final class _PayDeeplinkRule implements Rule {
  const _PayDeeplinkRule();

  @override
  String get id => 'PAY-DEEPLINK';

  @override
  Iterable<Finding> evaluate(RuleContext context) {
    if (context.kind != PayloadKind.paymentDeepLink) return const [];
    final stripped = Idna.asciiLower(
      context.input.replaceAll(RegExp(r'[\t\n\r]'), ''),
    );
    final String? evidence;
    if (stripped.startsWith('intent:')) {
      final parsed = parseIntentParams(context.input);
      final parts = <String>[
        if (parsed.scheme != null) 'scheme=${parsed.scheme}',
        if (parsed.package != null) 'package=${parsed.package}',
      ];
      evidence = parts.isEmpty ? 'intent:' : parts.join(', ');
    } else if (stripped.startsWith('upi://collect')) {
      evidence = 'upi://collect';
    } else {
      final colonIdx = stripped.indexOf(':');
      evidence = colonIdx == -1 ? null : stripped.substring(0, colonIdx + 1);
    }
    return [ruleCatalog[id]!.toFinding(evidence: evidence)];
  }
}

final class _TxtSmsPrefilledRule implements Rule {
  const _TxtSmsPrefilledRule();

  @override
  String get id => 'TXT-SMS-PREFILLED';

  @override
  Iterable<Finding> evaluate(RuleContext context) {
    if (context.kind != PayloadKind.sms) return const [];
    final body = _extractSmsBody(context.input);
    if (body == null || body.isEmpty) return const [];
    return [ruleCatalog[id]!.toFinding(evidence: body)];
  }

  static String? _extractSmsBody(String input) {
    final trimmed = input.trim();
    final qIdx = trimmed.indexOf('?');
    if (qIdx != -1) {
      final query = trimmed.substring(qIdx + 1);
      for (final param in query.split('&')) {
        final eqIdx = param.indexOf('=');
        if (eqIdx == -1) continue;
        final key = Idna.asciiLower(param.substring(0, eqIdx).trim());
        if (key == 'body') {
          final rawVal = param.substring(eqIdx + 1);
          try {
            return Uri.decodeQueryComponent(rawVal).trim();
          } on ArgumentError {
            return rawVal.trim();
          } on FormatException {
            return rawVal.trim();
          }
        }
      }
      return null;
    }

    // Also handle `smsto:<number>:<body>` / `sms:<number>:<body>`.
    final firstColon = trimmed.indexOf(':');
    if (firstColon == -1) return null;
    final secondColon = trimmed.indexOf(':', firstColon + 1);
    if (secondColon == -1) return null;
    final body = trimmed.substring(secondColon + 1).trim();
    return body.isEmpty ? null : body;
  }
}

final class _TxtTelRule implements Rule {
  const _TxtTelRule();

  @override
  String get id => 'TXT-TEL';

  @override
  Iterable<Finding> evaluate(RuleContext context) {
    if (context.kind != PayloadKind.tel) return const [];
    final colonIdx = context.input.indexOf(':');
    final number = colonIdx == -1
        ? ''
        : context.input.substring(colonIdx + 1).trim();
    return [
      ruleCatalog[id]!.toFinding(evidence: number.isEmpty ? null : number),
    ];
  }
}

final class _TxtWifiOpenRule implements Rule {
  const _TxtWifiOpenRule();

  @override
  String get id => 'TXT-WIFI-OPEN';

  @override
  Iterable<Finding> evaluate(RuleContext context) {
    if (context.kind != PayloadKind.wifi) return const [];
    final fields = _parseWifiFields(context.input);
    final authType = Idna.asciiLower(fields['t'] ?? '');
    if (authType != 'nopass') return const [];
    final ssid = fields['s'];
    final evidence = (ssid != null && ssid.isNotEmpty)
        ? 'T:nopass (S:$ssid)'
        : 'T:nopass';
    return [ruleCatalog[id]!.toFinding(evidence: evidence)];
  }

  static Map<String, String> _parseWifiFields(String input) {
    final trimmed = input.trim();
    final colonIdx = trimmed.indexOf(':');
    final rest = colonIdx == -1 ? trimmed : trimmed.substring(colonIdx + 1);
    final fields = <String, String>{};
    for (final segment in _splitUnescapedSemicolons(rest)) {
      if (segment.isEmpty) continue;
      final sepIdx = segment.indexOf(':');
      if (sepIdx <= 0) continue;
      final key = Idna.asciiLower(segment.substring(0, sepIdx).trim());
      final val = _unescapeWifi(segment.substring(sepIdx + 1));
      fields[key] = val;
    }
    return fields;
  }

  static List<String> _splitUnescapedSemicolons(String s) {
    final parts = <String>[];
    final current = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      final ch = s[i];
      if (ch == '\\' && i + 1 < s.length) {
        current.write(ch);
        current.write(s[i + 1]);
        i++;
      } else if (ch == ';') {
        parts.add(current.toString());
        current.clear();
      } else {
        current.write(ch);
      }
    }
    if (current.isNotEmpty) parts.add(current.toString());
    return parts;
  }

  static String _unescapeWifi(String s) {
    final out = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (s[i] == '\\' && i + 1 < s.length) {
        out.write(s[i + 1]);
        i++;
      } else {
        out.write(s[i]);
      }
    }
    return out.toString();
  }
}

final class _TxtEmailRule implements Rule {
  const _TxtEmailRule();

  @override
  String get id => 'TXT-EMAIL';

  @override
  Iterable<Finding> evaluate(RuleContext context) {
    if (context.kind != PayloadKind.email) return const [];
    final colonIdx = context.input.indexOf(':');
    if (colonIdx == -1) return [ruleCatalog[id]!.toFinding()];
    var addr = context.input.substring(colonIdx + 1);
    final qIdx = addr.indexOf('?');
    if (qIdx != -1) addr = addr.substring(0, qIdx);
    addr = addr.trim();
    return [ruleCatalog[id]!.toFinding(evidence: addr.isEmpty ? null : addr)];
  }
}

final class _TxtPlainRule implements Rule {
  const _TxtPlainRule();

  @override
  String get id => 'TXT-PLAIN';

  @override
  Iterable<Finding> evaluate(RuleContext context) {
    if (context.kind != PayloadKind.text) return const [];
    return [ruleCatalog[id]!.toFinding()];
  }
}
