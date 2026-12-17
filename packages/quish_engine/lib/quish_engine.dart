import 'src/model/report.dart';
import 'src/pipeline/classify.dart';
import 'src/pipeline/sanitize.dart';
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
    final sanitized = sanitizeInput(input);
    final kind = classifyPayload(sanitized.text);
    final findings = <Finding>[...sanitized.findings];
    if (kind == PayloadKind.text) {
      findings.add(ruleCatalog['TXT-PLAIN']!.toFinding());
    }
    final sorted = sortFindings(findings);
    final scored = score(sorted);
    return CheckReport(
      input: sanitized.text,
      kind: kind,
      findings: sorted,
      score: scored.score,
      verdict: scored.verdict,
      engineVersion: engineVersion,
      rulesetVersion: rulesetVersion,
    );
  }
}
