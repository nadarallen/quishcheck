import 'package:quish_engine/src/idna/idna.dart';
import 'package:test/test.dart';

void main() {
  test('invalid punycode does not throw from Idna', () {
    final result = Idna.decodeHost('xn--999999999999.example');
    expect(result.hasPunycode, isTrue);
    expect(result.hasUndecodable, isTrue);
    expect(result.unicodeHost, 'xn--999999999999.example');
    expect(Idna.toUnicode('xn--.example'), 'xn--.example');
  });

  test('mixed ascii and xn labels', () {
    final result = Idna.decodeHost('login.xn--bcher-kva.example');
    expect(result.hasPunycode, isTrue);
    expect(result.hasUndecodable, isFalse);
    expect(result.unicodeHost, 'login.b\u00FCcher.example');
    expect(
      Idna.toAscii('Login.B\u00FCcher.EXAMPLE'),
      'login.xn--bcher-kva.example',
    );
  });

  test('uppercase XN-- prefix handled', () {
    final result = Idna.decodeHost('XN--BCHER-KVA.EXAMPLE');
    expect(result.hasPunycode, isTrue);
    expect(result.hasUndecodable, isFalse);
    expect(result.unicodeHost, 'b\u00FCcher.example');
  });
}
