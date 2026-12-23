import 'package:quish_engine/src/url/parsed_url.dart';
import 'package:test/test.dart';

void main() {
  test('parses userinfo trick https://sbi.co.in@evil.example/', () {
    final parsed = ParsedUrl.tryParse('https://sbi.co.in@evil.example/');
    expect(parsed, isNotNull);
    expect(parsed!.hasUserinfo, isTrue);
    expect(parsed.userinfo, 'sbi.co.in');
    expect(parsed.asciiHost, 'evil.example');
    expect(parsed.registrableDomain, 'evil.example');
    expect(parsed.path, '/');
  });

  test('backslash treated as slash', () {
    final parsed = ParsedUrl.tryParse(r'https://example.com\login\verify');
    expect(parsed, isNotNull);
    expect(parsed!.hadBackslash, isTrue);
    expect(parsed.asciiHost, 'example.com');
    expect(parsed.path, '/login/verify');
  });

  test('schemeAssumed for bare host', () {
    final parsed = ParsedUrl.tryParse('sbi-kyc.example/login');
    expect(parsed, isNotNull);
    expect(parsed!.scheme, 'https');
    expect(parsed.schemeAssumed, isTrue);
    expect(parsed.asciiHost, 'sbi-kyc.example');
    expect(parsed.registrableDomain, 'sbi-kyc.example');
    expect(parsed.path, '/login');
  });

  test('registrable domain for multi-level suffix', () {
    final parsed = ParsedUrl.tryParse('https://netbanking.sub.example.co.in/p');
    expect(parsed, isNotNull);
    expect(parsed!.registrableDomain, 'example.co.in');
    expect(parsed.publicSuffix, 'co.in');
    expect(parsed.labelsLeftOfRegistrable, 2);
    expect(parsed.subdomainLabels, ['netbanking', 'sub']);
  });

  test('research section 5 browser vs Uri divergence table', () {
    // 1. Multiple '@' signs: last '@' wins
    final multiAt = ParsedUrl.tryParse('https://a:b@c@evil.example/');
    expect(multiAt, isNotNull);
    expect(multiAt!.hasUserinfo, isTrue);
    expect(multiAt.userinfo, 'a:b@c');
    expect(multiAt.asciiHost, 'evil.example');

    // 2. Missing or single slash after special scheme
    final noSlash = ParsedUrl.tryParse('https:evil.example');
    expect(noSlash, isNotNull);
    expect(noSlash!.scheme, 'https');
    expect(noSlash.asciiHost, 'evil.example');

    final oneSlash = ParsedUrl.tryParse('https:/evil.example/');
    expect(oneSlash, isNotNull);
    expect(oneSlash!.scheme, 'https');
    expect(oneSlash.asciiHost, 'evil.example');

    // 3. Percent-encoded host keeps raw evidence
    final encoded = ParsedUrl.tryParse('https://evil%2eexample/');
    expect(encoded, isNotNull);
    expect(encoded!.hasEncodedHost, isTrue);
    expect(encoded.rawHost, 'evil%2eexample');
    expect(encoded.asciiHost, 'evil.example');

    // 4. Ideographic full stop U+3002
    final cjkDot = ParsedUrl.tryParse('https://sbi\u3002co\u3002in/');
    expect(cjkDot, isNotNull);
    expect(cjkDot!.asciiHost, 'sbi.co.in');
    expect(cjkDot.registrableDomain, 'sbi.co.in');

    // 5. Full-width ASCII
    final fullWidth = ParsedUrl.tryParse('https://\uFF33\uFF22\uFF29.co.in/');
    expect(fullWidth, isNotNull);
    expect(fullWidth!.asciiHost, 'sbi.co.in');
    expect(fullWidth.registrableDomain, 'sbi.co.in');

    // 6. Tab inside host removed
    final tabHost = ParsedUrl.tryParse('https://ex\tample.com/');
    expect(tabHost, isNotNull);
    expect(tabHost!.asciiHost, 'example.com');

    // 7. Bare host:port without scheme
    final hostPort = ParsedUrl.tryParse('sbi.co.in:443/x');
    expect(hostPort, isNotNull);
    expect(hostPort!.schemeAssumed, isTrue);
    expect(hostPort.scheme, 'https');
    expect(hostPort.asciiHost, 'sbi.co.in');
    expect(hostPort.port, 443);
    expect(hostPort.path, '/x');

    // 8. Decimal and hex IP literals
    final decIp = ParsedUrl.tryParse('https://2130706433/');
    expect(decIp, isNotNull);
    expect(decIp!.ipLiteral, '127.0.0.1');
    expect(decIp.registrableDomain, isNull);

    final hexIp = ParsedUrl.tryParse('https://0x7f.1/');
    expect(hexIp, isNotNull);
    expect(hexIp!.ipLiteral, '127.0.0.1');

    // 9. Backslash + @ trick: real host is sbi.co.in, userinfo trick flagged
    final bsAt = ParsedUrl.tryParse(r'https://sbi.co.in\@evil.example/');
    expect(bsAt, isNotNull);
    expect(bsAt!.asciiHost, 'sbi.co.in');
    expect(bsAt.hadBackslash, isTrue);
    expect(bsAt.hasUserinfo, isTrue);
  });

  test('drops default-ignorable code points before IDNA', () {
    final parsed = ParsedUrl.tryParse('https://s\u00ADb\u200Bi\uFEFF.co.in/');
    expect(parsed, isNotNull);
    expect(parsed!.asciiHost, 'sbi.co.in');

    final wordJoiner = ParsedUrl.tryParse('https://ex\u2060ample.com/');
    expect(wordJoiner, isNotNull);
    expect(wordJoiner!.asciiHost, 'example.com');
  });

  test('normalises U+FF0E and U+FF61 full stops before IDNA', () {
    final fullwidthDot = ParsedUrl.tryParse('https://sbi\uFF0Eco\uFF0Ein/');
    expect(fullwidthDot, isNotNull);
    expect(fullwidthDot!.asciiHost, 'sbi.co.in');
    expect(fullwidthDot.registrableDomain, 'sbi.co.in');

    final halfwidthDot = ParsedUrl.tryParse('https://sbi\uFF61co\uFF61in/');
    expect(halfwidthDot, isNotNull);
    expect(halfwidthDot!.asciiHost, 'sbi.co.in');
    expect(halfwidthDot.registrableDomain, 'sbi.co.in');
  });

  test('garbage returns null, never throws', () {
    const garbage = <String>[
      '',
      '   ',
      'https://',
      '://',
      'https://[unclosed',
      'https://user@/',
      'https://example.com:99999/',
      'https://example.com:abc/',
      'https://a..b.com/',
      'https://hello world.com/',
      'https://example.123/',
      'not a url',
    ];
    for (final g in garbage) {
      expect(ParsedUrl.tryParse(g), isNull, reason: 'garbage: $g');
    }
  });
}
