import 'package:flutter_test/flutter_test.dart';

import '../../tool/coverage_gate.dart';

void main() {
  test('computes percentage over LF/LH', () {
    const lcov = '''
SF:lib/a.dart
LF:10
LH:9
end_of_record
SF:lib/b.dart
LF:3
LH:3
end_of_record
''';

    final result = computeCoverage(lcov, const []);
    expect(result.found, 13);
    expect(result.hit, 12);
    expect(result.percent, closeTo(92.307, 0.01));
  });

  test('excludes files by substring', () {
    const lcov = '''
SF:lib/a.dart
LF:10
LH:10
end_of_record
SF:lib/db/tables.g.dart
LF:100
LH:0
end_of_record
''';

    final result = computeCoverage(lcov, const ['.g.dart']);
    expect(result.found, 10);
    expect(result.hit, 10);
    expect(result.percent, 100.0);
  });

  test('zero lines found yields 0 not NaN', () {
    final result = computeCoverage('', const []);
    expect(result.found, 0);
    expect(result.hit, 0);
    expect(result.percent, 0.0);
    expect(result.percent.isNaN, isFalse);
  });
}
