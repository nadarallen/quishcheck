import 'package:quish_engine/quish_engine.dart';
import 'package:test/test.dart';

void main() {
  test('allow suppresses typosquat but not userinfo', () {
    const engine = QuishEngine(lists: UserLists(allow: {'paytrn.com'}));
    final report = engine.analyze('https://sbi.co.in@paytrn.com/');
    final ids = report.findings.map((f) => f.ruleId).toList();
    expect(ids, contains('LIST-ALLOW'));
    expect(ids, contains('URL-USERINFO'));
    expect(ids, isNot(contains('URL-TYPOSQUAT')));
    expect(report.verdict, Verdict.dangerous);
  });

  test('deny forces dangerous', () {
    const engine = QuishEngine(lists: UserLists(deny: {'example.com'}));
    final report = engine.analyze('https://example.com/');
    expect(report.verdict, Verdict.dangerous);
    expect(report.findings.map((f) => f.ruleId), contains('LIST-DENY'));
  });

  test('deny overrides allow when value is on both lists', () {
    const engine = QuishEngine(
      lists: UserLists(allow: {'example.com'}, deny: {'example.com'}),
    );
    final report = engine.analyze('https://example.com/');
    expect(report.verdict, Verdict.dangerous);
    final ids = report.findings.map((f) => f.ruleId).toList();
    expect(ids, contains('LIST-DENY'));
    expect(ids, isNot(contains('LIST-ALLOW')));
  });

  test('allow match is exact registrable, not suffix', () {
    const engine = QuishEngine(lists: UserLists(allow: {'example.com'}));
    final report = engine.analyze('https://example.com.evil.test/hdfc/login');
    final ids = report.findings.map((f) => f.ruleId).toList();
    expect(ids, isNot(contains('LIST-ALLOW')));
    expect(ids, contains('URL-BRAND-IN-PATH'));
  });

  test('normalize host to registrable ascii', () {
    expect(
      normalizeListValue('https://NetBanking.SBI.co.in/login?x=1'),
      'sbi.co.in',
    );
    expect(
      normalizeListValue('sub.B\u00FCcher.example'),
      'xn--bcher-kva.example',
    );
    expect(normalizeListValue('WWW.EXAMPLE.COM'), 'example.com');
  });

  test('normalize vpa lowercases', () {
    expect(normalizeListValue('Merchant.Shop@OKAXIS'), 'merchant.shop@okaxis');
    expect(isValidVpa('Merchant.Shop@OKAXIS'), isTrue);
    expect(isValidVpa('a@okaxis'), isFalse); // local part < 2 chars
    expect(isValidVpa('shop@123'), isFalse); // handle must start with letter
  });

  test('invalid value returns null', () {
    expect(normalizeListValue(''), isNull);
    expect(normalizeListValue('   '), isNull);
    expect(normalizeListValue('hello world'), isNull);
    expect(normalizeListValue('com'), isNull);
    expect(normalizeListValue('127.0.0.1'), isNull);
    expect(normalizeListValue('https://127.0.0.1/'), isNull);
    expect(normalizeListValue('javascript:alert(1)'), isNull);
    expect(normalizeListValue('https://sbi.co.in@evil.example/'), isNull);
  });

  test('recheck applies new lists and keeps findings about the raw input', () {
    const plain = QuishEngine();
    const allowing = QuishEngine(lists: UserLists(allow: {'example.com'}));
    for (final input in [
      'https://example.com/${'a' * 5000}',
      '\u202Ehttps://example.com/',
      'https://example.com/',
    ]) {
      final before = plain.analyze(input);
      final direct = allowing.analyze(input);
      final after = allowing.recheck(before);
      expect(
        after.findings.map((f) => '${f.ruleId} ${f.evidence}'),
        direct.findings.map((f) => '${f.ruleId} ${f.evidence}'),
      );
      expect(after.verdict, direct.verdict);
      expect(after.score, direct.score);
      expect(after.input, direct.input);
    }
  });

  test('every finding of the sanitizer is known to recheck', () {
    final ids = [
      for (final input in ['a' * 5000, 'a\u202Eb'])
        ...const QuishEngine().analyze(input).findings.map((f) => f.ruleId),
    ].where((id) => id.startsWith('INPUT-'));
    expect(ids.toSet(), {'INPUT-TOO-LONG', 'INPUT-BIDI-CONTROL'});
  });
}
