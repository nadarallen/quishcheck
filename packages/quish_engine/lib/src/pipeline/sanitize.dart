import '../model/report.dart';
import '../rules/catalog.dart';

const int maxInputLength = 4096;

/// The rules that look at the raw input, before it is cut and trimmed.
const Set<String> sanitizeRuleIds = {'INPUT-TOO-LONG', 'INPUT-BIDI-CONTROL'};

final class SanitizeResult {
  const SanitizeResult({required this.text, required this.findings});

  final String text;
  final List<Finding> findings;
}

SanitizeResult sanitizeInput(String raw) {
  final findings = <Finding>[];
  var text = raw;

  if (text.length > maxInputLength) {
    var end = maxInputLength;
    final last = text.codeUnitAt(end - 1);
    final next = text.codeUnitAt(end);
    if (_isHighSurrogate(last) && _isLowSurrogate(next)) {
      end--;
    }
    text = text.substring(0, end);
    findings.add(
      ruleCatalog['INPUT-TOO-LONG']!.toFinding(
        evidence: '${raw.length} characters',
      ),
    );
  }

  final badCode = _findFirstBidiOrControl(text);
  if (badCode != null) {
    final hex = badCode.toRadixString(16).toUpperCase().padLeft(4, '0');
    findings.add(
      ruleCatalog['INPUT-BIDI-CONTROL']!.toFinding(evidence: 'U+$hex'),
    );
  }

  return SanitizeResult(text: text.trim(), findings: findings);
}

bool _isHighSurrogate(int unit) => unit >= 0xD800 && unit <= 0xDBFF;

bool _isLowSurrogate(int unit) => unit >= 0xDC00 && unit <= 0xDFFF;

int? _findFirstBidiOrControl(String text) {
  for (var i = 0; i < text.length; i++) {
    final c = text.codeUnitAt(i);
    if (_isDisallowedControlOrBidi(c)) {
      return c;
    }
  }
  return null;
}

bool _isDisallowedControlOrBidi(int c) {
  // C0 controls except \t (0x09), \n (0x0A), \r (0x0D), plus DEL and C1 controls.
  if (c < 0x20) {
    return c != 0x09 && c != 0x0A && c != 0x0D;
  }
  if (c == 0x7F || (c >= 0x80 && c <= 0x9F)) {
    return true;
  }
  // Bidi marks, embeddings, overrides, isolates.
  if (c == 0x200E || c == 0x200F) return true;
  if (c >= 0x202A && c <= 0x202E) return true;
  if (c >= 0x2066 && c <= 0x2069) return true;
  return false;
}
