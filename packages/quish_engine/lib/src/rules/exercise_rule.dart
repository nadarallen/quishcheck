import '../model/report.dart';
import 'rule.dart';

/// User exercise (U-4): implement `URL-HYPHEN-HEAVY`.
///
/// Specification:
/// - Rule ID: `URL-HYPHEN-HEAVY`
/// - Severity: `Severity.low`
/// - Suppressible: `true` (suppressed when the host is on the user's allowlist)
/// - Condition: fires when any dot-separated label in `context.url?.host`
///   contains 3 or more `-` characters.
/// - Punycode exception: for labels starting with `xn--`, the two hyphens
///   immediately following `xn` do not count toward the 3-hyphen threshold.
///
/// Steps to complete:
/// 1. Register `URL-HYPHEN-HEAVY` in `packages/quish_engine/lib/src/rules/catalog.dart`.
/// 2. Implement `evaluate` below to return a `Finding` when the condition holds.
/// 3. Add `const UrlHyphenHeavyRule()` to the rule list in `url_basic_rules.dart`.
/// 4. Remove the `skip:` arguments in `packages/quish_engine/test/rules/exercise_rule_test.dart`
///    and run `dart test` in `packages/quish_engine`.
final class UrlHyphenHeavyRule implements Rule {
  const UrlHyphenHeavyRule();

  @override
  String get id => 'URL-HYPHEN-HEAVY';

  @override
  Iterable<Finding> evaluate(RuleContext context) => const [];
}
