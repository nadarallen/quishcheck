import 'data/psl_data.g.dart';
import 'idna/idna.dart';

final class PslResult {
  const PslResult({
    required this.registrableDomain,
    required this.publicSuffix,
    required this.isListedSuffix,
  });

  /// The eTLD+1 (e.g. `example.co.in`), or `null` for a bare suffix or IP.
  final String? registrableDomain;

  /// The matched public suffix (e.g. `co.in`), or `null` if invalid/IP.
  final String? publicSuffix;

  /// True when an explicit ICANN PSL rule or a reserved test TLD matched.
  final bool isListedSuffix;
}

abstract final class Psl {
  static final Set<String> _exactRules = _parseLines(pslExactRulesData);
  static final Set<String> _wildcardRules = _parseLines(pslWildcardRulesData);
  static final Set<String> _exceptionRules = _parseLines(pslExceptionRulesData);

  static const Set<String> _reservedTestTlds = {'example', 'test', 'invalid'};

  static Set<String> _parseLines(String raw) {
    final result = <String>{};
    for (final line in raw.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.isNotEmpty) result.add(trimmed);
    }
    return result;
  }

  static PslResult lookup(String asciiHost) {
    if (asciiHost.isEmpty ||
        asciiHost.startsWith('.') ||
        asciiHost.contains(':') ||
        asciiHost.contains('[') ||
        asciiHost.contains(']')) {
      return const PslResult(
        registrableDomain: null,
        publicSuffix: null,
        isListedSuffix: false,
      );
    }

    final lower = Idna.asciiLower(asciiHost);
    final labels = lower.split('.');
    for (final label in labels) {
      if (label.isEmpty || !_isAsciiHostLabel(label)) {
        return const PslResult(
          registrableDomain: null,
          publicSuffix: null,
          isListedSuffix: false,
        );
      }
    }

    // Numeric last label cannot be a valid DNS TLD (covers IPv4 literals).
    if (_isAllDigits(labels.last)) {
      return const PslResult(
        registrableDomain: null,
        publicSuffix: null,
        isListedSuffix: false,
      );
    }

    int? suffixLen;
    var isListed = false;

    // 1. Exception rules always prevail (PSL specification).
    for (var i = 0; i < labels.length; i++) {
      final candidate = labels.sublist(i).join('.');
      if (_exceptionRules.contains(candidate)) {
        suffixLen = (labels.length - i) - 1;
        isListed = true;
        break;
      }
    }

    // 2. Otherwise pick the prevailing (longest) exact or wildcard rule.
    if (suffixLen == null) {
      var bestRuleLen = 0;
      for (var i = 0; i < labels.length; i++) {
        final candidate = labels.sublist(i).join('.');
        final tailLen = labels.length - i;
        if (_exactRules.contains(candidate) && tailLen > bestRuleLen) {
          bestRuleLen = tailLen;
          isListed = true;
        }
        if (i > 0 &&
            _wildcardRules.contains(candidate) &&
            (tailLen + 1) > bestRuleLen) {
          bestRuleLen = tailLen + 1;
          isListed = true;
        }
      }
      // 3. Default '*' rule when no explicit rule matched.
      suffixLen = bestRuleLen > 0 ? bestRuleLen : 1;
      if (!isListed && _reservedTestTlds.contains(labels.last)) {
        isListed = true;
      }
    }

    final suffix = labels.sublist(labels.length - suffixLen).join('.');
    if (labels.length <= suffixLen) {
      return PslResult(
        registrableDomain: null,
        publicSuffix: suffix,
        isListedSuffix: isListed,
      );
    }

    final reg = labels.sublist(labels.length - suffixLen - 1).join('.');
    return PslResult(
      registrableDomain: reg,
      publicSuffix: suffix,
      isListedSuffix: isListed,
    );
  }

  static String? registrableDomain(String asciiHost) =>
      lookup(asciiHost).registrableDomain;

  static String? publicSuffix(String asciiHost) =>
      lookup(asciiHost).publicSuffix;

  static bool hasKnownSuffix(String asciiHost) {
    final res = lookup(asciiHost);
    return res.registrableDomain != null && res.isListedSuffix;
  }

  static bool _isAsciiHostLabel(String label) {
    for (var i = 0; i < label.length; i++) {
      final c = label.codeUnitAt(i);
      if (c <= 0x20 || c >= 0x7F) return false;
    }
    return true;
  }

  static bool _isAllDigits(String s) {
    if (s.isEmpty) return false;
    for (var i = 0; i < s.length; i++) {
      final c = s.codeUnitAt(i);
      if (c < 0x30 || c > 0x39) return false;
    }
    return true;
  }
}
