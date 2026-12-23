import 'package:quish_engine/quish_engine.dart';
import 'package:test/test.dart';

void main() {
  const engine = QuishEngine();

  List<String> ruleIds(String input) =>
      engine.analyze(input).findings.map((f) => f.ruleId).toList();

  group('PAY-DEEPLINK', () {
    test('intent with upi scheme is payment deeplink', () {
      final report = engine.analyze(
        'intent://pay#Intent;scheme=upi;package=net.one97.paytm;end',
      );
      expect(report.kind, PayloadKind.paymentDeepLink);
      expect(report.verdict, Verdict.caution);
      final finding = report.findings.singleWhere(
        (f) => f.ruleId == 'PAY-DEEPLINK',
      );
      expect(finding.evidence, 'scheme=upi, package=net.one97.paytm');
    });

    test('upi://collect, tez:, phonepe:, paytmmp: fire PAY-DEEPLINK', () {
      for (final input in [
        'upi://collect?pa=shop@okaxis',
        'tez://upi/pay?pa=shop@okaxis',
        'phonepe://pay?pa=shop@okaxis',
        'paytmmp://pay?pa=shop@okaxis',
      ]) {
        final report = engine.analyze(input);
        expect(report.kind, PayloadKind.paymentDeepLink, reason: input);
        expect(
          report.findings.map((f) => f.ruleId),
          contains('PAY-DEEPLINK'),
          reason: input,
        );
      }
    });

    test('non-payment intent is url, not PAY-DEEPLINK', () {
      final report = engine.analyze('intent://scan/#Intent;scheme=zxing;end');
      expect(report.kind, PayloadKind.url);
      expect(
        report.findings.map((f) => f.ruleId),
        contains('URL-SCHEME-DANGEROUS'),
      );
      expect(
        report.findings.map((f) => f.ruleId),
        isNot(contains('PAY-DEEPLINK')),
      );
    });
  });

  group('TXT-SMS-PREFILLED', () {
    test('sms with body', () {
      final report = engine.analyze(
        'sms:+919999999999?body=Verify%20OTP%20now',
      );
      expect(report.kind, PayloadKind.sms);
      expect(report.verdict, Verdict.caution);
      final finding = report.findings.singleWhere(
        (f) => f.ruleId == 'TXT-SMS-PREFILLED',
      );
      expect(finding.evidence, 'Verify OTP now');
    });

    test('smsto with body', () {
      final report = engine.analyze('smsto:56767:ACTIVATE');
      expect(report.kind, PayloadKind.sms);
      expect(
        report.findings.map((f) => f.ruleId),
        contains('TXT-SMS-PREFILLED'),
      );
    });

    test('smsto without body', () {
      final report = engine.analyze('smsto:+919999999999');
      expect(report.kind, PayloadKind.sms);
      expect(
        report.findings.map((f) => f.ruleId),
        isNot(contains('TXT-SMS-PREFILLED')),
      );
      expect(report.verdict, Verdict.noFlags);
    });

    test('sms with empty body does not fire', () {
      expect(
        ruleIds('sms:+919999999999?body='),
        isNot(contains('TXT-SMS-PREFILLED')),
      );
    });
  });

  group('TXT-TEL', () {
    test('fires info finding for tel:', () {
      final report = engine.analyze('tel:+919999999999');
      expect(report.kind, PayloadKind.tel);
      expect(report.verdict, Verdict.noFlags);
      final finding = report.findings.singleWhere((f) => f.ruleId == 'TXT-TEL');
      expect(finding.severity, Severity.info);
      expect(finding.evidence, '+919999999999');
    });

    test('does not fire on plain text', () {
      expect(ruleIds('call 9999999999'), isNot(contains('TXT-TEL')));
    });
  });

  group('TXT-WIFI-OPEN', () {
    test('wifi nopass', () {
      final report = engine.analyze('WIFI:T:nopass;S:FreeAirportWifi;;');
      expect(report.kind, PayloadKind.wifi);
      expect(report.verdict, Verdict.noFlags);
      final finding = report.findings.singleWhere(
        (f) => f.ruleId == 'TXT-WIFI-OPEN',
      );
      expect(finding.severity, Severity.info);
      expect(finding.evidence, 'T:nopass (S:FreeAirportWifi)');
    });

    test('wifi WPA is info-free', () {
      final report = engine.analyze('WIFI:T:WPA;S:HomeNet;P:s3cret\\;pass;;');
      expect(report.kind, PayloadKind.wifi);
      expect(report.findings, isEmpty);
      expect(report.verdict, Verdict.noFlags);
    });
  });

  group('TXT-EMAIL', () {
    test('fires info finding for mailto:', () {
      final report = engine.analyze('mailto:help@example.com?subject=Test');
      expect(report.kind, PayloadKind.email);
      expect(report.verdict, Verdict.noFlags);
      final finding = report.findings.singleWhere(
        (f) => f.ruleId == 'TXT-EMAIL',
      );
      expect(finding.severity, Severity.info);
      expect(finding.evidence, 'help@example.com');
    });

    test('does not fire on bare email classified as text', () {
      final report = engine.analyze('user@example.com');
      expect(report.kind, PayloadKind.text);
      expect(report.findings.map((f) => f.ruleId), contains('TXT-PLAIN'));
      expect(
        report.findings.map((f) => f.ruleId),
        isNot(contains('TXT-EMAIL')),
      );
    });
  });

  group('TXT-PLAIN', () {
    test('fires info finding on plain text', () {
      final report = engine.analyze('hello world');
      expect(report.kind, PayloadKind.text);
      expect(report.verdict, Verdict.noFlags);
      expect(report.findings.map((f) => f.ruleId), ['TXT-PLAIN']);
    });

    test('does not fire on non-text payloads', () {
      expect(ruleIds('https://example.com/'), isNot(contains('TXT-PLAIN')));
      expect(ruleIds('tel:100'), isNot(contains('TXT-PLAIN')));
    });
  });

  test('empty intent block never throws', () {
    for (final input in [
      'intent://x#Intent;end',
      'intent:#Intent;end',
      'INTENT://pay#INTENT;END',
      'intent://x#Intent;ending',
      'intent://x#Intent;end;scheme=upi',
    ]) {
      expect(() => engine.analyze(input), returnsNormally, reason: input);
    }
  });

  test('https intent mentioning pay stays dangerous', () {
    for (final input in [
      'intent://paypal.example/#Intent;scheme=https;end',
      'intent://pay.example/#Intent;scheme=http;end',
      'intent://x.example/#Intent;scheme=https;'
          'S.browser_fallback_url=https://pay.example;end',
      'intent://shop.example/#Intent;scheme=https;package=a.pay;end',
      'intent://paypal.example/',
      'intent://evil.example/#Intent;scheme=upi;end#Intent;scheme=https;end',
    ]) {
      final report = engine.analyze(input);
      expect(report.kind, PayloadKind.url, reason: input);
      expect(report.verdict, Verdict.dangerous, reason: input);
      expect(
        report.findings.map((f) => f.ruleId),
        contains('URL-SCHEME-DANGEROUS'),
        reason: input,
      );
    }
  });

  test('intent with a payment-app package is a payment link', () {
    for (final package in ['net.one97.paytm', 'com.phonepe.app']) {
      expect(
        ruleIds('intent://x#Intent;package=$package;end'),
        contains('PAY-DEEPLINK'),
        reason: package,
      );
    }
  });

  test('smsto/sms body containing ? is kept', () {
    for (final (input, body) in [
      ('smsto:123:go to x.example?a=1', 'go to x.example?a=1'),
      ('SMSTO:123:really?', 'really?'),
      ('sms:123:really?', 'really?'),
      ('sms:123?body=a:b', 'a:b'),
    ]) {
      final finding = engine
          .analyze(input)
          .findings
          .singleWhere((f) => f.ruleId == 'TXT-SMS-PREFILLED');
      expect(finding.evidence, body, reason: input);
    }
  });

  test('escaped ; in a wifi field does not start a new field', () {
    for (final input in [
      r'WIFI:T:WPA;S:x\;T:nopass;;',
      r'WIFI:S:x\;T:nopass;T:WPA;;',
    ]) {
      expect(ruleIds(input), isNot(contains('TXT-WIFI-OPEN')), reason: input);
    }
  });
}
