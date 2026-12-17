import 'package:quish_engine/quish_engine.dart';
import 'package:quish_engine/src/scoring.dart';
import 'package:test/test.dart';

Finding _f(String id, Severity severity, {int? weight}) => Finding(
  ruleId: id,
  severity: severity,
  weight: weight ?? severity.defaultWeight,
  title: id,
  explanation: 'Explanation for $id.',
  suppressible: false,
);

void main() {
  test('score caps at 100', () {
    final result = score([_f('A', Severity.critical), _f('B', Severity.high)]);
    expect(result.score, 100);
    expect(result.verdict, Verdict.dangerous);
  });

  test('any critical forces dangerous even at score 0-weight sum', () {
    final result = score([_f('CRIT-ZERO', Severity.critical, weight: 0)]);
    expect(result.score, 0);
    expect(result.verdict, Verdict.dangerous);
  });

  test('bands: 19 noFlags, 20 caution, 49 caution, 50 dangerous', () {
    expect(
      score([_f('R19', Severity.low, weight: 19)]).verdict,
      Verdict.noFlags,
    );
    expect(
      score([_f('R20', Severity.low, weight: 20)]).verdict,
      Verdict.caution,
    );
    expect(
      score([_f('R49', Severity.medium, weight: 49)]).verdict,
      Verdict.caution,
    );
    expect(
      score([_f('R50', Severity.high, weight: 50)]).verdict,
      Verdict.dangerous,
    );
  });

  test('findings sorted by severity then id', () {
    final sorted = sortFindings([
      _f('Z-LOW', Severity.low),
      _f('B-HIGH', Severity.high),
      _f('A-HIGH', Severity.high),
      _f('A-CRIT', Severity.critical),
      _f('M-INFO', Severity.info),
    ]);
    expect(sorted.map((f) => f.ruleId).toList(), [
      'A-CRIT',
      'A-HIGH',
      'B-HIGH',
      'Z-LOW',
      'M-INFO',
    ]);
  });
}
