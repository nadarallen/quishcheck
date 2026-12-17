import 'package:quish_engine/src/pipeline/sanitize.dart';
import 'package:test/test.dart';

void main() {
  test('truncates at 4096 without splitting surrogate', () {
    // 4095 'a's + 1 surrogate pair (2 UTF-16 code units) + trailing 'b' => 4098 code units.
    // Index 4095 is high surrogate, index 4096 is low surrogate, so cutoff must be 4095.
    const emoji = '\u{1F600}'; // 2 UTF-16 code units
    final input =
        '${'a' * 4095}$emoji'
        'b';
    expect(input.length, 4098);

    final result = sanitizeInput(input);
    expect(result.text.length, 4095);
    expect(result.findings.map((f) => f.ruleId), ['INPUT-TOO-LONG']);
  });

  test('flags U+202E with escaped evidence', () {
    final result = sanitizeInput('https://example.com/\u202Eexe.txt');
    expect(result.findings, hasLength(1));
    final finding = result.findings.single;
    expect(finding.ruleId, 'INPUT-BIDI-CONTROL');
    expect(finding.evidence, 'U+202E');
  });

  test('newline and tab are not controls', () {
    final result = sanitizeInput('line1\n\tline2\r\n');
    expect(result.findings, isEmpty);
    expect(result.text, 'line1\n\tline2');
  });

  test('flags C0 and C1 control characters', () {
    expect(sanitizeInput('abc\x00def').findings.single.evidence, 'U+0000');
    expect(sanitizeInput('abc\x85def').findings.single.evidence, 'U+0085');
  });
}
