import 'model/report.dart';

List<Finding> sortFindings(Iterable<Finding> findings) {
  final sorted = findings.toList();
  sorted.sort((a, b) {
    final bySeverity = b.severity.index.compareTo(a.severity.index);
    if (bySeverity != 0) return bySeverity;
    return a.ruleId.compareTo(b.ruleId);
  });
  return sorted;
}

({int score, Verdict verdict}) score(List<Finding> findings) {
  var total = 0;
  var hasCritical = false;
  for (final finding in findings) {
    total += finding.weight;
    if (finding.severity == Severity.critical) {
      hasCritical = true;
    }
  }
  final capped = total.clamp(0, 100);
  final Verdict verdict;
  if (hasCritical || capped >= 50) {
    verdict = Verdict.dangerous;
  } else if (capped >= 20) {
    verdict = Verdict.caution;
  } else {
    verdict = Verdict.noFlags;
  }
  return (score: capped, verdict: verdict);
}
