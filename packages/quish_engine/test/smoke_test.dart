import 'package:quish_engine/quish_engine.dart';
import 'package:test/test.dart';

void main() {
  test('analyze never throws on empty string', () {
    final report = const QuishEngine().analyze('');
    expect(report.kind, PayloadKind.text);
    expect(report.verdict, Verdict.noFlags);
    expect(report.findings.single.ruleId, 'TXT-PLAIN');
  });

  test('versions are non-empty', () {
    expect(engineVersion, isNotEmpty);
    expect(rulesetVersion, isNotEmpty);
  });
}
