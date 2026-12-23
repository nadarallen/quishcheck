import 'package:quish_engine/src/url/ip_literal.dart';
import 'package:test/test.dart';

void main() {
  test('ip literal forms canonicalise to 127.0.0.1', () {
    const forms = <String>[
      '127.0.0.1',
      '2130706433',
      '0177.0.0.1',
      '0177.0000.0000.0001',
      '0x7f.1',
      '0x7f.0.0.1',
      '0x7f000001',
      '127.1',
      '127.0.1',
      '127.0.0.1.',
    ];

    for (final form in forms) {
      expect(IpLiteral.parse(form), '127.0.0.1', reason: 'form: $form');
    }
  });

  test('ipv6 bracketed', () {
    expect(IpLiteral.parse('[::1]'), '::1');
    expect(IpLiteral.parse('[0:0:0:0:0:0:0:1]'), '::1');
    expect(IpLiteral.parse('[2001:0DB8::0001]'), '2001:db8::1');
    expect(IpLiteral.parse('[::ffff:127.0.0.1]'), '::ffff:7f00:1');
  });

  test('invalid ip literals return null', () {
    expect(IpLiteral.parse(''), isNull);
    expect(IpLiteral.parse('example.com'), isNull);
    expect(IpLiteral.parse('1.2.3.4.5'), isNull);
    expect(IpLiteral.parse('256.0.0.1'), isNull);
    expect(IpLiteral.parse('018.0.0.1'), isNull);
    expect(IpLiteral.parse('::1'), isNull);
    expect(IpLiteral.parse('[::1'), isNull);
    expect(IpLiteral.parse('[invalid]'), isNull);
  });
}
