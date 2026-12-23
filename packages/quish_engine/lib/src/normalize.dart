import 'idna/idna.dart';
import 'url/parsed_url.dart';

final RegExp _vpaRe = RegExp(
  r'^[a-zA-Z0-9._-]{2,256}@[a-zA-Z][a-zA-Z0-9.-]{1,63}$',
);

final RegExp _whitespaceRe = RegExp(r'\s');

bool isValidVpa(String s) => _vpaRe.hasMatch(s);

/// Normalises a raw user list entry:
/// - a URL or host becomes the ASCII registrable domain, lower-cased;
/// - text that looks like a VPA becomes the lower-cased VPA;
/// - anything else returns `null`.
String? normalizeListValue(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty || _whitespaceRe.hasMatch(trimmed)) return null;

  if (isValidVpa(trimmed)) {
    return Idna.asciiLower(trimmed);
  }

  final parsed = ParsedUrl.tryParse(trimmed);
  if (parsed == null || parsed.hasUserinfo) return null;
  return parsed.registrableDomain;
}
