import 'package:quish_engine/quish_engine.dart';
import 'package:quish_engine/src/rules/url_brand_rules.dart';
import 'package:test/test.dart';

void main() {
  const engine = QuishEngine();

  List<String> ruleIds(String input) =>
      engine.analyze(input).findings.map((f) => f.ruleId).toList();

  group('URL-IDN-PUNYCODE', () {
    test('fires on xn-- label', () {
      expect(
        ruleIds('https://xn--bcher-kva.example/'),
        contains('URL-IDN-PUNYCODE'),
      );
    });

    test('does not fire on plain ASCII host', () {
      expect(
        ruleIds('https://example.com/'),
        isNot(contains('URL-IDN-PUNYCODE')),
      );
    });

    test('undecodable punycode reports undecodable evidence', () {
      final report = engine.analyze('https://xn--999999999999.example/');
      final finding = report.findings.firstWhere(
        (f) => f.ruleId == 'URL-IDN-PUNYCODE',
      );
      expect(finding.evidence, 'undecodable');
    });
  });

  group('URL-IDN-MIXED-SCRIPT', () {
    test('mixed script: Cyrillic а in sbi label', () {
      // 'sb\u0430' (Latin 's','b' + Cyrillic 'а' U+0430)
      expect(
        ruleIds('https://sb\u0430.example/'),
        contains('URL-IDN-MIXED-SCRIPT'),
      );
    });

    test('does not fire on single-script label', () {
      expect(
        ruleIds('https://\u0456\u0441\u0456\u0441\u0456.bank.in/'),
        isNot(contains('URL-IDN-MIXED-SCRIPT')),
      );
    });

    test('digits and hyphens are neutral', () {
      expect(
        ruleIds('https://sbi-123.example/'),
        isNot(contains('URL-IDN-MIXED-SCRIPT')),
      );
      expect(
        ruleIds('https://\u0430\u0431-123.example/'),
        isNot(contains('URL-IDN-MIXED-SCRIPT')),
      );
    });

    test('fires on punycoded mixed-script label', () {
      // xn--sb-xkc.example decodes to sbа.example (Cyrillic а)
      expect(
        ruleIds('https://xn--sb-xkc.example/'),
        contains('URL-IDN-MIXED-SCRIPT'),
      );
    });
  });

  group('URL-CONFUSABLE-BRAND', () {
    test('confusable skeleton matches brand (rn for m)', () {
      expect(ruleIds('https://paytrn.com/'), contains('URL-CONFUSABLE-BRAND'));
    });

    test('all-Cyrillic look-alike triggers confusable brand', () {
      // 'ісісі' in Cyrillic (U+0456, U+0441, U+0456, U+0441, U+0456)
      expect(
        ruleIds('https://\u0456\u0441\u0456\u0441\u0456.bank.in/'),
        contains('URL-CONFUSABLE-BRAND'),
      );
    });

    test('official domain does not trigger confusable brand', () {
      expect(
        ruleIds('https://paytm.com/'),
        isNot(contains('URL-CONFUSABLE-BRAND')),
      );
      expect(
        ruleIds('https://icici.bank.in/'),
        isNot(contains('URL-CONFUSABLE-BRAND')),
      );
    });
  });

  group('URL-SHORTENER', () {
    test('fires on bundled shortener domain', () {
      expect(ruleIds('https://bit.ly/3xyz'), contains('URL-SHORTENER'));
    });

    test('does not fire on non-shortener domain', () {
      expect(
        ruleIds('https://example.com/3xyz'),
        isNot(contains('URL-SHORTENER')),
      );
    });
  });

  group('URL-TLD-RISKY', () {
    test('fires on risky TLD', () {
      expect(ruleIds('https://login-check.icu/'), contains('URL-TLD-RISKY'));
    });

    test('does not fire on standard TLD', () {
      expect(ruleIds('https://example.com/'), isNot(contains('URL-TLD-RISKY')));
    });
  });

  group('URL-TYPOSQUAT', () {
    test('typosquat: paytrn vs paytm', () {
      expect(ruleIds('https://paytrn.com/'), contains('URL-TYPOSQUAT'));
    });

    test('typosquat: exact official domain never fires', () {
      expect(ruleIds('https://paytm.com/'), isNot(contains('URL-TYPOSQUAT')));
      expect(ruleIds('https://sbi.bank.in/'), isNot(contains('URL-TYPOSQUAT')));
    });

    test('short label distance 1 only', () {
      // 'sbx' vs 'sbi' is distance 1 -> fires
      expect(ruleIds('https://sbx.example/'), contains('URL-TYPOSQUAT'));
      // 'pay' vs 'paytm' has length 3 (< 5) and distance 2 -> does not fire
      expect(ruleIds('https://pay.example/'), isNot(contains('URL-TYPOSQUAT')));
    });

    test('listed shortener is not a typosquat', () {
      for (final u in ['https://t.co/x', 'https://t.ly/x', 'https://x.gd/x']) {
        expect(ruleIds(u), isNot(contains('URL-TYPOSQUAT')), reason: u);
      }
    });

    test('equal brand label on another public suffix is not a typosquat', () {
      for (final u in [
        'https://google.co.uk/',
        'https://amazon.co.uk/',
        'https://sbi.co.uk/',
        'https://fb.co/',
        'https://wa.link/',
      ]) {
        expect(ruleIds(u), isNot(contains('URL-TYPOSQUAT')), reason: u);
      }
    });

    test('short 1-2 char brand one edit away is flagged', () {
      // 'fc' is distance 1 from 'fb' (fb.com); 'go' is distance 1 from 'g' (g.co)
      expect(ruleIds('https://fc.example/'), contains('URL-TYPOSQUAT'));
      expect(ruleIds('https://go.example/'), contains('URL-TYPOSQUAT'));
      // 'zz' is distance 2 from all 1-2 char brands -> does not fire
      expect(ruleIds('https://zz.example/'), isNot(contains('URL-TYPOSQUAT')));
    });
  });

  group('URL-BRAND-IN-SUBDOMAIN', () {
    test('brand in subdomain: sbi.co.in.kyc-update.example', () {
      expect(
        ruleIds('https://sbi.co.in.kyc-update.example/'),
        contains('URL-BRAND-IN-SUBDOMAIN'),
      );
    });

    test('official domain with brand keyword is clean', () {
      final report = engine.analyze('https://retail.onlinesbi.sbi/sbi/login');
      expect(
        report.findings.map((f) => f.ruleId),
        isNot(contains('URL-BRAND-IN-SUBDOMAIN')),
      );
      expect(
        report.findings.map((f) => f.ruleId),
        isNot(contains('URL-BRAND-IN-PATH')),
      );
    });

    test('explicit brand keywords catch googlepay and yonosbi subdomains', () {
      for (final u in [
        'https://googlepay.example.com/',
        'https://yonosbi.example.com/',
        'https://indiapost.example.com/',
      ]) {
        expect(ruleIds(u), contains('URL-BRAND-IN-SUBDOMAIN'), reason: u);
      }
    });
  });

  group('URL-BRAND-IN-PATH', () {
    test('brand in path: example.com/hdfc/login', () {
      expect(
        ruleIds('https://example.com/hdfc/login'),
        contains('URL-BRAND-IN-PATH'),
      );
    });

    test('does not fire on clean path without brand', () {
      expect(
        ruleIds('https://example.com/about/contact'),
        isNot(contains('URL-BRAND-IN-PATH')),
      );
    });

    test('common words are not brand keywords', () {
      for (final u in [
        'https://example.com/post/123',
        'https://example.com/?post=5',
        'https://example.com/yes',
        'https://example.com/live',
        'https://example.com/office',
        'https://example.com/federal',
        'https://example.com/bank',
      ]) {
        expect(ruleIds(u), isNot(contains('URL-BRAND-IN-PATH')), reason: u);
      }
      for (final u in [
        'https://yes.bank.evil.example/',
        'https://live.evil.example/',
        'https://office.evil.example/',
        'https://federal.evil.example/',
      ]) {
        expect(
          ruleIds(u),
          isNot(contains('URL-BRAND-IN-SUBDOMAIN')),
          reason: u,
        );
      }
    });
  });

  group('URL-BRAND-OTHER-DOMAIN', () {
    test('flags low on brand keyword with unlisted domain ending', () {
      for (final u in ['https://paytm.xyz/', 'https://google.co.uk/']) {
        final report = engine.analyze(u);
        final matches = report.findings
            .where((f) => f.ruleId == 'URL-BRAND-OTHER-DOMAIN')
            .toList();
        expect(matches, hasLength(1), reason: u);
        expect(matches.single.severity, Severity.low, reason: u);
        expect(
          matches.single.explanation,
          contains('legitimate regional site'),
          reason: u,
        );
        expect(
          matches.single.explanation,
          contains('check the full address'),
          reason: u,
        );
        expect(
          report.findings.map((f) => f.ruleId),
          isNot(contains('URL-TYPOSQUAT')),
          reason: u,
        );
      }
    });

    test('does not fire on official domains or listed shorteners', () {
      for (final u in [
        'https://google.com/',
        'https://google.co.in/',
        'https://paytm.com/',
        'https://bit.ly/x',
        'https://t.co/x',
        'https://t.ly/x',
      ]) {
        expect(
          ruleIds(u),
          isNot(contains('URL-BRAND-OTHER-DOMAIN')),
          reason: u,
        );
      }
    });

    test('never fires together with URL-TYPOSQUAT on the same domain', () {
      for (final u in [
        'https://yonosbi.example/',
        'https://gpay.example/',
        'https://paytmm.example/',
      ]) {
        final ids = ruleIds(u);
        expect(
          ids.contains('URL-BRAND-OTHER-DOMAIN') &&
              ids.contains('URL-TYPOSQUAT'),
          isFalse,
          reason: '$u produced $ids',
        );
      }
    });
  });

  test('upiTokens replace keywords as VPA tokens when present', () {
    final catalog = BrandCatalog.fromData(
      'a\tA\ta.example\tkwa\ttoka\ta bank\nb\tB\tb.example\tkwb\t\t',
    );
    expect(catalog.payeeTermTokens['kwa'], {'toka'});
    expect(catalog.payeeTermTokens['a bank'], {'toka'});
    expect(catalog.payeeTermTokens['kwb'], {'kwb'});
  });
}
