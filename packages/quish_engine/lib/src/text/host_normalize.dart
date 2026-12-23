/// Normalises host strings before IDNA conversion per UTS #46 / IDNA mapping:
/// - maps U+3002, U+FF0E, U+FF61 to `.`
/// - maps full-width ASCII (U+FF01..U+FF5E) to ASCII
/// - drops default-ignorable U+00AD, U+200B, U+2060, U+FEFF
String normalizeIdnaHost(String host) {
  final out = StringBuffer();
  for (var i = 0; i < host.length; i++) {
    final c = host.codeUnitAt(i);
    if (c == 0x00AD || c == 0x200B || c == 0x2060 || c == 0xFEFF) {
      continue;
    }
    if (c == 0x3002 || c == 0xFF0E || c == 0xFF61) {
      out.writeCharCode(0x2E);
      continue;
    }
    if (c >= 0xFF01 && c <= 0xFF5E) {
      out.writeCharCode(c - 0xFEE0);
      continue;
    }
    out.writeCharCode(c);
  }
  return out.toString();
}
