import 'package:quish_engine/quish_engine.dart';
import 'package:quish_engine/src/pipeline/classify.dart';
import 'package:test/test.dart';

void main() {
  test('classifies each kind', () {
    const cases = <(String, PayloadKind)>[
      ('https://example.com/path', PayloadKind.url),
      ('javascript:alert(1)', PayloadKind.url),
      ('upi://pay?pa=shop@okaxis', PayloadKind.upi),
      ('upi://pay?pa=a@b&am=10', PayloadKind.upi),
      ('upi://collect?pa=a@b', PayloadKind.paymentDeepLink),
      ('phonepe://pay?pa=a@b', PayloadKind.paymentDeepLink),
      ('tez://upi/pay?pa=a@b', PayloadKind.paymentDeepLink),
      ('paytmmp://pay?pa=a@b', PayloadKind.paymentDeepLink),
      ('intent://pay#Intent;scheme=upi;end', PayloadKind.paymentDeepLink),
      ('sms:+919999999999?body=hi', PayloadKind.sms),
      ('smsto:12345:hello', PayloadKind.sms),
      ('tel:+919999999999', PayloadKind.tel),
      ('TEL:100', PayloadKind.tel),
      ('mailto:support@example.com', PayloadKind.email),
      ('MAILTO:a@b.example', PayloadKind.email),
      ('WIFI:T:nopass;S:FreeWifi;;', PayloadKind.wifi),
      ('wifi:T:WPA;S:Home;P:secret;;', PayloadKind.wifi),
      ('hello world', PayloadKind.text),
      ('Note: meeting at 10:30', PayloadKind.text),
    ];

    for (final (input, expected) in cases) {
      expect(classifyPayload(input), expected, reason: 'input: $input');
    }
  });

  test('bare domain is url', () {
    expect(classifyPayload('sbi-kyc.example'), PayloadKind.url);
    expect(classifyPayload('sbi-kyc.example/login'), PayloadKind.url);
  });

  test('bare dotted IP is url', () {
    expect(classifyPayload('203.0.113.5/app.apk'), PayloadKind.url);
    expect(classifyPayload('192.168.1.1'), PayloadKind.url);
    expect(classifyPayload('192.168.1.1:8080'), PayloadKind.url);
    expect(classifyPayload('127.1/a.apk'), PayloadKind.url);
    expect(classifyPayload('2130706433/a.apk'), PayloadKind.url);
    expect(classifyPayload('[::1]/a.apk'), PayloadKind.url);
    expect(classifyPayload('[::1]:8080/a.apk'), PayloadKind.url);
    expect(classifyPayload('1.2.3'), PayloadKind.text);
    expect(classifyPayload('192.168.1.999'), PayloadKind.text);
    expect(classifyPayload('9876543210'), PayloadKind.text);
  });

  test('"hello world" is text', () {
    expect(classifyPayload('hello world'), PayloadKind.text);
  });

  test('UPI scheme is case-insensitive', () {
    expect(classifyPayload('UPI://PAY?pa=shop@okaxis'), PayloadKind.upi);
    expect(classifyPayload('Upi://Pay?pa=shop@okaxis'), PayloadKind.upi);
    expect(
      classifyPayload('UPI://COLLECT?pa=shop@okaxis'),
      PayloadKind.paymentDeepLink,
    );
  });

  test('bare email address is text, not url', () {
    expect(classifyPayload('john.doe@gmail.example'), PayloadKind.text);
    expect(classifyPayload('sbi.co.in@evil.example/login'), PayloadKind.url);
    expect(classifyPayload('user@evil.example:8080'), PayloadKind.url);
  });

  test('userinfo tricks without path or port stay urls', () {
    expect(classifyPayload('sbi.co.in@evil.example'), PayloadKind.url);
    expect(classifyPayload('user:pass@evil.example'), PayloadKind.url);
    expect(classifyPayload('sbi.co.in@203.0.113.5'), PayloadKind.url);
    expect(classifyPayload('jane@203.0.113.5'), PayloadKind.url);
  });

  test('ASCII tab, CR, and LF are stripped before scheme detection', () {
    expect(classifyPayload('jav\tascript:alert(1)'), PayloadKind.url);
    expect(classifyPayload('ht\nttps://example.com/'), PayloadKind.url);
    expect(classifyPayload('da\rta:text/plain,hi'), PayloadKind.url);
    expect(classifyPayload('hello\nexample.com'), PayloadKind.text);
  });

  test('short and integer IP forms need a letter in the path', () {
    for (final input in ['127.1/a.apk', '2130706433/login']) {
      expect(classifyPayload(input), PayloadKind.url, reason: input);
    }
    for (final input in [
      '24/7',
      '1/2',
      '2024/01',
      '1.5/2',
      '10.30/-',
      '2130706433?q=abc',
    ]) {
      expect(classifyPayload(input), PayloadKind.text, reason: input);
    }
  });
}
