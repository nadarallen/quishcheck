import 'package:quish_engine/quish_engine.dart';
import 'package:test/test.dart';

void main() {
  const engine = QuishEngine();

  List<String> ruleIds(String input) =>
      engine.analyze(input).findings.map((f) => f.ruleId).toList();

  group('URL-SCHEME-DANGEROUS', () {
    test('fires on javascript, data, file, vbscript, non-payment intent', () {
      for (final input in [
        'javascript:alert(1)',
        'data:text/html,<script>alert(1)</script>',
        'file:///etc/passwd',
        'vbscript:msgbox(1)',
        'intent://scan/#Intent;scheme=zxing;end',
      ]) {
        expect(ruleIds(input), contains('URL-SCHEME-DANGEROUS'), reason: input);
      }
    });

    test('does not fire on https or http', () {
      expect(
        ruleIds('https://example.com/'),
        isNot(contains('URL-SCHEME-DANGEROUS')),
      );
      expect(
        ruleIds('http://example.com/'),
        isNot(contains('URL-SCHEME-DANGEROUS')),
      );
    });

    test('edge case: uppercase JAVASCRIPT scheme fires', () {
      expect(ruleIds('JAVASCRIPT:alert(1)'), contains('URL-SCHEME-DANGEROUS'));
    });

    test('edge case: tab, CR, or LF inside scheme fires', () {
      expect(
        ruleIds('jav\tascript:alert(1)'),
        contains('URL-SCHEME-DANGEROUS'),
      );
      expect(
        ruleIds('jav\nas\rcript:alert(1)'),
        contains('URL-SCHEME-DANGEROUS'),
      );
    });
  });

  group('URL-SCHEME-HTTP', () {
    test('fires on explicit http://', () {
      expect(ruleIds('http://example.com/'), contains('URL-SCHEME-HTTP'));
    });

    test('does not fire on https://', () {
      expect(
        ruleIds('https://example.com/'),
        isNot(contains('URL-SCHEME-HTTP')),
      );
    });

    test('edge case: bare host with assumed https does not fire', () {
      expect(ruleIds('example.com/path'), isNot(contains('URL-SCHEME-HTTP')));
    });
  });

  group('URL-HOST-IP', () {
    test('fires on IPv4 literal', () {
      expect(ruleIds('https://198.51.100.1/'), contains('URL-HOST-IP'));
    });

    test('does not fire on domain host', () {
      expect(ruleIds('https://example.com/'), isNot(contains('URL-HOST-IP')));
    });

    test('edge case: single-int, hex, octal, and IPv6 fire', () {
      for (final input in [
        'https://2130706433/',
        'https://0x7f.1/',
        'https://0177.0.0.1/',
        'https://[::1]/',
      ]) {
        expect(ruleIds(input), contains('URL-HOST-IP'), reason: input);
      }
    });

    test('bare dotted IP with apk path is a dangerous url', () {
      final r = engine.analyze('203.0.113.5/app.apk');
      expect(r.kind, PayloadKind.url);
      expect(r.verdict, Verdict.dangerous);
      expect(
        r.findings.map((f) => f.ruleId),
        containsAll(['URL-HOST-IP', 'URL-APK-DOWNLOAD']),
      );

      final bareIp = engine.analyze('192.168.1.1');
      expect(bareIp.kind, PayloadKind.url);
      expect(bareIp.verdict, Verdict.caution);
      expect(bareIp.findings.map((f) => f.ruleId), contains('URL-HOST-IP'));
    });
  });

  group('URL-USERINFO', () {
    test('fires on userinfo @ sign', () {
      expect(
        ruleIds('https://sbi.co.in@evil.example/'),
        contains('URL-USERINFO'),
      );
    });

    test('does not fire on @ in path', () {
      expect(
        ruleIds('https://example.com/@channel'),
        isNot(contains('URL-USERINFO')),
      );
    });

    test('edge case: backslash-@ and %40 tricks fire', () {
      expect(
        ruleIds(r'https://sbi.co.in\@evil.example/'),
        contains('URL-USERINFO'),
      );
      expect(
        ruleIds('https://sbi.co.in%40evil.example/'),
        contains('URL-USERINFO'),
      );
    });

    test('domain-shaped local part without path is still userinfo', () {
      for (final input in [
        'sbi.co.in@evil.example',
        'user:pass@evil.example',
      ]) {
        final report = engine.analyze(input);
        expect(report.kind, PayloadKind.url, reason: input);
        expect(
          report.findings.map((f) => f.ruleId),
          contains('URL-USERINFO'),
          reason: input,
        );
      }
    });

    test('bare email is not flagged as userinfo', () {
      final report = engine.analyze('john.doe@gmail.example');
      expect(report.kind, PayloadKind.text);
      expect(report.verdict, Verdict.noFlags);
      expect(
        report.findings.map((f) => f.ruleId),
        isNot(contains('URL-USERINFO')),
      );
    });
  });

  group('URL-NONSTD-PORT', () {
    test('fires on non-standard port 8443', () {
      expect(ruleIds('https://example.com:8443/'), contains('URL-NONSTD-PORT'));
    });

    test('does not fire when no port', () {
      expect(
        ruleIds('https://example.com/'),
        isNot(contains('URL-NONSTD-PORT')),
      );
    });

    test('edge case: explicit :443 and :80 are not non-standard', () {
      expect(
        ruleIds('https://example.com:443/'),
        isNot(contains('URL-NONSTD-PORT')),
      );
      expect(
        ruleIds('http://example.com:80/'),
        isNot(contains('URL-NONSTD-PORT')),
      );
    });
  });

  group('URL-ENCODED-HOST', () {
    test('fires on %2e in host', () {
      expect(ruleIds('https://evil%2eexample/'), contains('URL-ENCODED-HOST'));
    });

    test('does not fire on percent-encoding in path only', () {
      expect(
        ruleIds('https://example.com/a%20b'),
        isNot(contains('URL-ENCODED-HOST')),
      );
    });

    test('edge case: uppercase %2E in host fires', () {
      expect(ruleIds('https://evil%2Eexample/'), contains('URL-ENCODED-HOST'));
    });
  });

  group('URL-DEEP-SUBDOMAINS', () {
    test('fires on 4 or more labels left of registrable domain', () {
      expect(
        ruleIds('https://a.b.c.d.example.com/'),
        contains('URL-DEEP-SUBDOMAINS'),
      );
    });

    test('does not fire on 3 labels left of registrable domain', () {
      expect(
        ruleIds('https://a.b.c.example.com/'),
        isNot(contains('URL-DEEP-SUBDOMAINS')),
      );
    });

    test('edge case: multi-level suffix co.in counts from registrable', () {
      expect(
        ruleIds('https://a.b.c.d.example.co.in/'),
        contains('URL-DEEP-SUBDOMAINS'),
      );
      expect(
        ruleIds('https://a.b.c.example.co.in/'),
        isNot(contains('URL-DEEP-SUBDOMAINS')),
      );
    });
  });

  group('URL-LONG-HOST', () {
    test('fires on host length > 60 (boundary 61)', () {
      final host = '${'a' * 53}.example';
      expect(host.length, 61);
      expect(ruleIds('https://$host/'), contains('URL-LONG-HOST'));
    });

    test('does not fire on host length <= 60', () {
      final host = '${'a' * 52}.example';
      expect(host.length, 60);
      expect(ruleIds('https://$host/'), isNot(contains('URL-LONG-HOST')));
    });

    test('edge case: long path does not trigger URL-LONG-HOST', () {
      expect(
        ruleIds('https://example.com/${'a' * 80}'),
        isNot(contains('URL-LONG-HOST')),
      );
    });
  });

  group('URL-LURE-KEYWORDS', () {
    test('fires on lure keyword in path or query', () {
      expect(
        ruleIds('https://example.com/kyc/update'),
        contains('URL-LURE-KEYWORDS'),
      );
      expect(
        ruleIds('https://example.com/page?action=verify'),
        contains('URL-LURE-KEYWORDS'),
      );
    });

    test('does not fire on clean path', () {
      expect(
        ruleIds('https://example.com/docs/getting-started'),
        isNot(contains('URL-LURE-KEYWORDS')),
      );
    });

    test('edge case: matches whole words only, not substrings', () {
      expect(
        ruleIds('https://example.com/freedom/reclaim'),
        isNot(contains('URL-LURE-KEYWORDS')),
      );
      expect(
        ruleIds('https://example.com/electricity-bill/pay'),
        contains('URL-LURE-KEYWORDS'),
      );
    });
  });

  group('URL-APK-DOWNLOAD', () {
    test('fires on path ending with .apk', () {
      expect(
        ruleIds('https://example.com/downloads/update.apk'),
        contains('URL-APK-DOWNLOAD'),
      );
    });

    test('does not fire on non-apk extension', () {
      expect(
        ruleIds('https://example.com/downloads/guide.pdf'),
        isNot(contains('URL-APK-DOWNLOAD')),
      );
    });

    test('edge case: uppercase .APK, .apk?x=1, and query .apk fire', () {
      expect(
        ruleIds('https://example.com/APP.APK'),
        contains('URL-APK-DOWNLOAD'),
      );
      expect(
        ruleIds('https://example.com/app.apk?x=1'),
        contains('URL-APK-DOWNLOAD'),
      );
      expect(
        ruleIds('https://example.com/dl?file=kyc-update.apk&v=2'),
        contains('URL-APK-DOWNLOAD'),
      );
    });
  });

  group('URL-UNPARSABLE', () {
    test('fires on unparsable explicit-scheme URLs', () {
      for (final input in [
        'https://a..b.example/x.apk',
        'https://sbi-kyc..evil.example/login.apk',
        'http://evil.example../a.apk',
        'https://evil.example:65536/a.apk',
        'https://sbi.co.in%00.evil.example/a.apk',
      ]) {
        final report = engine.analyze(input);
        expect(report.kind, PayloadKind.url, reason: input);
        expect(report.verdict, isNot(Verdict.noFlags), reason: input);
        expect(
          report.findings.map((f) => f.ruleId),
          contains('URL-UNPARSABLE'),
          reason: input,
        );
      }
    });

    test('does not fire on valid URL', () {
      expect(
        ruleIds('https://example.com/'),
        isNot(contains('URL-UNPARSABLE')),
      );
    });
  });
}
