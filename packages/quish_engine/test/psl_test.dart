import 'package:quish_engine/src/idna/idna.dart';
import 'package:quish_engine/src/psl.dart';
import 'package:test/test.dart';

void main() {
  test('psl: test_psl.txt ICANN cases', () {
    // Copied from packages/quish_engine/data/test_psl.txt
    // (upstream PSL commit fe28800c4579a7f3e65de62170b99e847a0c4f8e, CC0 1.0).
    //
    // Left out:
    // - the 4 commented `.local` lines;
    // - the 4 `uk.com` cases (test_psl.txt lines 35-38), because `uk.com` is in
    //   the PSL PRIVATE section and this engine bundles the ICANN section only.
    const icannCases = <(String input, String? expected)>[
      // null / empty
      ('', null),
      // Mixed case
      ('COM', null),
      ('example.COM', 'example.com'),
      ('WwW.example.COM', 'example.com'),
      // Leading dot
      ('.com', null),
      ('.example', null),
      ('.example.com', null),
      ('.example.example', null),
      // Unlisted TLD (default '*' rule)
      ('example', null),
      ('example.example', 'example.example'),
      ('b.example.example', 'example.example'),
      ('a.b.example.example', 'example.example'),
      // TLD with only 1 rule
      ('biz', null),
      ('domain.biz', 'domain.biz'),
      ('b.domain.biz', 'domain.biz'),
      ('a.b.domain.biz', 'domain.biz'),
      // TLD with some 2-level rules
      ('com', null),
      ('example.com', 'example.com'),
      ('b.example.com', 'example.com'),
      ('a.b.example.com', 'example.com'),
      ('test.ac', 'test.ac'),
      // TLD with only 1 (wildcard) rule
      ('mm', null),
      ('c.mm', null),
      ('b.c.mm', 'b.c.mm'),
      ('a.b.c.mm', 'b.c.mm'),
      // More complex TLD
      ('jp', null),
      ('test.jp', 'test.jp'),
      ('www.test.jp', 'test.jp'),
      ('ac.jp', null),
      ('test.ac.jp', 'test.ac.jp'),
      ('www.test.ac.jp', 'test.ac.jp'),
      ('kyoto.jp', null),
      ('test.kyoto.jp', 'test.kyoto.jp'),
      ('ide.kyoto.jp', null),
      ('b.ide.kyoto.jp', 'b.ide.kyoto.jp'),
      ('a.b.ide.kyoto.jp', 'b.ide.kyoto.jp'),
      ('c.kobe.jp', null),
      ('b.c.kobe.jp', 'b.c.kobe.jp'),
      ('a.b.c.kobe.jp', 'b.c.kobe.jp'),
      ('city.kobe.jp', 'city.kobe.jp'),
      ('www.city.kobe.jp', 'city.kobe.jp'),
      // TLD with a wildcard rule and exceptions
      ('ck', null),
      ('test.ck', null),
      ('b.test.ck', 'b.test.ck'),
      ('a.b.test.ck', 'b.test.ck'),
      ('www.ck', 'www.ck'),
      ('www.www.ck', 'www.ck'),
      // US K12
      ('us', null),
      ('test.us', 'test.us'),
      ('www.test.us', 'test.us'),
      ('ak.us', null),
      ('test.ak.us', 'test.ak.us'),
      ('www.test.ak.us', 'test.ak.us'),
      ('k12.ak.us', null),
      ('test.k12.ak.us', 'test.k12.ak.us'),
      ('www.test.k12.ak.us', 'test.k12.ak.us'),
      // IDN labels (punycoded)
      ('xn--85x722f.com.cn', 'xn--85x722f.com.cn'),
      ('xn--85x722f.xn--55qx5d.cn', 'xn--85x722f.xn--55qx5d.cn'),
      ('www.xn--85x722f.xn--55qx5d.cn', 'xn--85x722f.xn--55qx5d.cn'),
      ('shishi.xn--55qx5d.cn', 'shishi.xn--55qx5d.cn'),
      ('xn--55qx5d.cn', null),
      ('xn--85x722f.xn--fiqs8s', 'xn--85x722f.xn--fiqs8s'),
      ('www.xn--85x722f.xn--fiqs8s', 'xn--85x722f.xn--fiqs8s'),
      ('shishi.xn--fiqs8s', 'shishi.xn--fiqs8s'),
      ('xn--fiqs8s', null),
    ];

    expect(icannCases.length, greaterThanOrEqualTo(40));
    for (final (input, expected) in icannCases) {
      expect(
        Psl.registrableDomain(input),
        expected,
        reason: 'ICANN case: $input',
      );
    }
  });

  test('psl: hand-written Indian and kawasaki.jp cases', () {
    // Hand-written cases (not from test_psl.txt).
    const cases = <(String input, String? expected)>[
      ('co.in', null),
      ('example.co.in', 'example.co.in'),
      ('www.example.co.in', 'example.co.in'),
      ('bank.in', null),
      ('sbi.bank.in', 'sbi.bank.in'),
      ('www.hdfc.bank.in', 'hdfc.bank.in'),
      ('kawasaki.jp', 'kawasaki.jp'),
      ('c.kawasaki.jp', null),
      ('b.c.kawasaki.jp', 'b.c.kawasaki.jp'),
      ('a.b.kawasaki.jp', 'a.b.kawasaki.jp'),
      ('city.kawasaki.jp', 'city.kawasaki.jp'),
      ('www.city.kawasaki.jp', 'city.kawasaki.jp'),
    ];

    for (final (input, expected) in cases) {
      expect(Psl.registrableDomain(input), expected, reason: 'case: $input');
    }
    // Unicode IDN converted via Idna.toAscii before lookup
    expect(
      Psl.registrableDomain(Idna.toAscii('www.食狮.公司.cn')),
      'xn--85x722f.xn--55qx5d.cn',
    );
  });

  test('psl: returns null for IP literals and invalid hosts', () {
    expect(Psl.registrableDomain('127.0.0.1'), isNull);
    expect(Psl.registrableDomain('2130706433'), isNull);
    expect(Psl.registrableDomain('::1'), isNull);
    expect(Psl.registrableDomain('[::1]'), isNull);
    expect(Psl.registrableDomain('a..b.com'), isNull);
    expect(Psl.registrableDomain('bad host.com'), isNull);
  });

  test('psl: hasKnownSuffix distinguishes listed suffixes from filenames', () {
    expect(Psl.hasKnownSuffix('sbi.co.in'), isTrue);
    expect(Psl.hasKnownSuffix('sbi-kyc.example'), isTrue);
    expect(Psl.hasKnownSuffix('evil.test'), isTrue);
    expect(Psl.hasKnownSuffix('notes.txt'), isFalse);
    expect(Psl.hasKnownSuffix('photo.jpg'), isFalse);
  });
}
