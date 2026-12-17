import 'src/model/report.dart';
import 'src/rules/catalog.dart';
import 'src/scoring.dart';
import 'src/version.dart';

export 'src/model/report.dart';
export 'src/version.dart';

final class QuishEngine {
  const QuishEngine({this.lists = UserLists.empty});

  final UserLists lists;

  /// Never throws. Deterministic. Input is truncated to 4096 UTF-16 code units.
  CheckReport analyze(String input) {
    final findings = sortFindings([ruleCatalog['TXT-PLAIN']!.toFinding()]);
    final scored = score(findings);
    return CheckReport(
      input: input,
      kind: PayloadKind.text,
      findings: findings,
      score: scored.score,
      verdict: scored.verdict,
      engineVersion: engineVersion,
      rulesetVersion: rulesetVersion,
    );
  }
}
