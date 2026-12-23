import 'model/report.dart';
import 'rules/catalog.dart';

/// Applies [lists] to [findings] in place:
/// - A match on [UserLists.deny] adds `LIST-DENY` (taking precedence over allow).
/// - Otherwise a match on [UserLists.allow] drops suppressible findings and
///   adds `LIST-ALLOW`.
void applyUserLists(
  List<Finding> findings,
  UserLists lists, {
  String? registrableDomain,
  String? vpa,
}) {
  final denyMatch = _match(lists.deny, registrableDomain, vpa);
  if (denyMatch != null) {
    findings.add(ruleCatalog['LIST-DENY']!.toFinding(evidence: denyMatch));
    return;
  }

  final allowMatch = _match(lists.allow, registrableDomain, vpa);
  if (allowMatch != null) {
    findings.removeWhere((f) => f.suppressible);
    findings.add(ruleCatalog['LIST-ALLOW']!.toFinding(evidence: allowMatch));
  }
}

String? _match(Set<String> entries, String? registrableDomain, String? vpa) {
  if (entries.isEmpty) return null;
  if (registrableDomain != null && entries.contains(registrableDomain)) {
    return registrableDomain;
  }
  if (vpa != null && entries.contains(vpa)) {
    return vpa;
  }
  return null;
}
