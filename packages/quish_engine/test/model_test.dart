import 'package:quish_engine/quish_engine.dart';
import 'package:quish_engine/src/rules/catalog.dart';
import 'package:test/test.dart';

void main() {
  test('report json round-trips exactly', () {
    final report = CheckReport(
      schema: 1,
      input: 'upi://pay?pa=shop@okaxis&pn=Shop&am=10',
      kind: PayloadKind.upi,
      displayTarget: 'shop@okaxis',
      registrableDomain: null,
      upi: const UpiPayment(
        payeeVpa: 'shop@okaxis',
        payeeName: 'Shop',
        amount: '10',
        currency: 'INR',
        note: 'order',
        merchantCode: '5411',
        txnRef: 'tx1',
        mode: '02',
        handle: 'okaxis',
        duplicateKeys: ['am'],
      ),
      findings: const [
        Finding(
          ruleId: 'UPI-DUPLICATE-PARAM',
          severity: Severity.high,
          weight: 45,
          title: 'Repeated UPI parameter',
          explanation: 'Repeats a parameter.',
          evidence: 'am',
          suppressible: false,
        ),
        Finding(
          ruleId: 'UPI-AMOUNT-PREFILLED',
          severity: Severity.medium,
          weight: 25,
          title: 'Pre-filled payment amount',
          explanation: 'Amount is pre-filled.',
          evidence: '10',
          suppressible: false,
        ),
      ],
      score: 70,
      verdict: Verdict.dangerous,
      engineVersion: engineVersion,
      rulesetVersion: rulesetVersion,
    );

    final decoded = CheckReport.fromJson(report.toJson());
    expect(decoded, equals(report));
    expect(decoded.hashCode, equals(report.hashCode));
  });

  test('fromJson rejects unknown schema with FormatException', () {
    final json = const QuishEngine().analyze('hello').toJson();
    json['schema'] = 99;
    expect(() => CheckReport.fromJson(json), throwsFormatException);
  });

  test('catalog contains every rule id listed in API_CONTRACTS', () {
    const expectedIds = [
      'INPUT-TOO-LONG',
      'INPUT-BIDI-CONTROL',
      'URL-SCHEME-DANGEROUS',
      'URL-SCHEME-HTTP',
      'URL-HOST-IP',
      'URL-USERINFO',
      'URL-NONSTD-PORT',
      'URL-ENCODED-HOST',
      'URL-IDN-PUNYCODE',
      'URL-IDN-MIXED-SCRIPT',
      'URL-CONFUSABLE-BRAND',
      'URL-SHORTENER',
      'URL-TLD-RISKY',
      'URL-TYPOSQUAT',
      'URL-BRAND-IN-SUBDOMAIN',
      'URL-BRAND-IN-PATH',
      'URL-BRAND-OTHER-DOMAIN',
      'URL-DEEP-SUBDOMAINS',
      'URL-LONG-HOST',
      'URL-LURE-KEYWORDS',
      'URL-APK-DOWNLOAD',
      'URL-UNPARSABLE',
      'UPI-MALFORMED',
      'UPI-DUPLICATE-PARAM',
      'UPI-AMOUNT-PREFILLED',
      'UPI-LURE-NOTE',
      'UPI-BRAND-MISMATCH',
      'UPI-UNKNOWN-HANDLE',
      'UPI-PERSONAL-VPA',
      'UPI-NON-INR',
      'PAY-DEEPLINK',
      'TXT-SMS-PREFILLED',
      'TXT-TEL',
      'TXT-WIFI-OPEN',
      'TXT-EMAIL',
      'TXT-PLAIN',
      'LIST-DENY',
      'LIST-ALLOW',
    ];

    expect(ruleCatalog.keys, containsAll(expectedIds));
    expect(ruleCatalog.length, expectedIds.length);
    for (final meta in ruleCatalog.values) {
      expect(meta.title.length, lessThanOrEqualTo(60));
      expect(meta.explanation.length, lessThanOrEqualTo(280));
      expect(meta.weight, meta.severity.defaultWeight);
    }
  });
}
