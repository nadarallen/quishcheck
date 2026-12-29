import 'src/idna/idna.dart';
import 'src/lists.dart';
import 'src/model/report.dart';
import 'src/normalize.dart' show isValidVpa;
import 'src/pipeline/classify.dart';
import 'src/pipeline/sanitize.dart';
import 'src/rules/catalog.dart';
import 'src/rules/payload_rules.dart';
import 'src/rules/rule.dart';
import 'src/rules/upi_rules.dart';
import 'src/rules/url_basic_rules.dart';
import 'src/rules/url_brand_rules.dart';
import 'src/scoring.dart';
import 'src/upi/upi_parser.dart';
import 'src/url/parsed_url.dart';
import 'src/version.dart';

export 'src/model/report.dart';
export 'src/normalize.dart' show isValidVpa, normalizeListValue;
export 'src/version.dart';

final class QuishEngine {
  const QuishEngine({this.lists = UserLists.empty});

  final UserLists lists;

  /// Never throws. Deterministic. Input is truncated to 4096 UTF-16 code units.
  CheckReport analyze(String input) => _analyze(sanitizeInput(input));

  /// Applies this engine's [lists] to an earlier [report]. Its input is already
  /// cut and trimmed, so the findings about the raw input are taken over.
  CheckReport recheck(CheckReport report) {
    final again = sanitizeInput(report.input);
    final known = {for (final f in again.findings) f.ruleId};
    return _analyze(
      SanitizeResult(
        text: again.text,
        findings: [
          for (final f in report.findings)
            if (sanitizeRuleIds.contains(f.ruleId) && !known.contains(f.ruleId))
              f,
          ...again.findings,
        ],
      ),
    );
  }

  CheckReport _analyze(SanitizeResult sanitized) {
    final kind = classifyPayload(sanitized.text);
    final findings = <Finding>[...sanitized.findings];

    ParsedUrl? parsedUrl;
    UpiPayment? upiPayment;
    String? displayTarget;
    String? registrableDomain;
    String? normalizedVpa;

    if (kind == PayloadKind.url) {
      parsedUrl = ParsedUrl.tryParse(sanitized.text);
      if (parsedUrl != null) {
        if (parsedUrl.unicodeHost.isNotEmpty) {
          displayTarget = parsedUrl.unicodeHost;
        }
        registrableDomain = parsedUrl.registrableDomain;
        final ctx = RuleContext(
          input: sanitized.text,
          kind: kind,
          url: parsedUrl,
        );
        for (final rule in urlBasicRules) {
          findings.addAll(rule.evaluate(ctx));
        }
        for (final rule in urlBrandRules) {
          findings.addAll(rule.evaluate(ctx));
        }
      } else {
        findings.add(ruleCatalog['URL-UNPARSABLE']!.toFinding());
      }
    } else if (kind == PayloadKind.upi) {
      final upiResult = UpiParser.parse(sanitized.text);
      upiPayment = upiResult.payment;
      final pa = upiPayment.payeeVpa;
      if (pa != null) {
        final lowerPa = Idna.asciiLower(pa);
        displayTarget = lowerPa;
        if (isValidVpa(pa)) {
          normalizedVpa = lowerPa;
        }
      }
      final ctx = RuleContext(
        input: sanitized.text,
        kind: kind,
        upi: upiResult,
      );
      for (final rule in upiRules) {
        findings.addAll(rule.evaluate(ctx));
      }
    } else {
      final ctx = RuleContext(input: sanitized.text, kind: kind);
      for (final rule in payloadRules) {
        findings.addAll(rule.evaluate(ctx));
      }
    }

    applyUserLists(
      findings,
      lists,
      registrableDomain: registrableDomain,
      vpa: normalizedVpa,
    );

    final sorted = sortFindings(findings);
    final scored = score(sorted);
    return CheckReport(
      input: sanitized.text,
      kind: kind,
      displayTarget: displayTarget,
      registrableDomain: registrableDomain,
      upi: upiPayment,
      findings: sorted,
      score: scored.score,
      verdict: scored.verdict,
      engineVersion: engineVersion,
      rulesetVersion: rulesetVersion,
    );
  }
}
