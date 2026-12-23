import '../idna/idna.dart';

/// The `scheme=` and `package=` of an Android `#Intent;...;end` block.
/// `hasBlock` is false when there is no `#Intent;` marker at all.
({bool hasBlock, String? scheme, String? package}) parseIntentParams(
  String input,
) {
  final lower = Idna.asciiLower(input);
  final marker = lower.indexOf('#intent;');
  if (marker == -1) return (hasBlock: false, scheme: null, package: null);
  final start = marker + '#intent;'.length;
  final end = lower.indexOf(';end', start);
  final body = end == -1 ? input.substring(start) : input.substring(start, end);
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
  return (hasBlock: true, scheme: scheme, package: package);
}
