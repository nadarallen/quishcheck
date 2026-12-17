import 'src/version.dart';

export 'src/version.dart';

enum PayloadKind { url, upi, paymentDeepLink, sms, tel, email, wifi, text }

enum Severity { info, low, medium, high, critical }

enum Verdict { noFlags, caution, dangerous }

final class UserLists {
  const UserLists({this.allow = const {}, this.deny = const {}});

  final Set<String> allow;
  final Set<String> deny;

  static const empty = UserLists();
}

final class Finding {
  const Finding({
    required this.ruleId,
    required this.severity,
    required this.weight,
    required this.title,
    required this.explanation,
    this.evidence,
    required this.suppressible,
  });

  final String ruleId;
  final Severity severity;
  final int weight;
  final String title;
  final String explanation;
  final String? evidence;
  final bool suppressible;
}

final class UpiPayment {
  const UpiPayment({
    this.payeeVpa,
    this.payeeName,
    this.amount,
    this.currency,
    this.note,
    this.merchantCode,
    this.txnRef,
    this.mode,
    this.handle,
    this.duplicateKeys = const [],
  });

  final String? payeeVpa;
  final String? payeeName;
  final String? amount;
  final String? currency;
  final String? note;
  final String? merchantCode;
  final String? txnRef;
  final String? mode;
  final String? handle;
  final List<String> duplicateKeys;
}

final class CheckReport {
  const CheckReport({
    this.schema = 1,
    required this.input,
    required this.kind,
    this.displayTarget,
    this.registrableDomain,
    this.upi,
    required this.findings,
    required this.score,
    required this.verdict,
    required this.engineVersion,
    required this.rulesetVersion,
  });

  final int schema;
  final String input;
  final PayloadKind kind;
  final String? displayTarget;
  final String? registrableDomain;
  final UpiPayment? upi;
  final List<Finding> findings;
  final int score;
  final Verdict verdict;
  final String engineVersion;
  final String rulesetVersion;

  Map<String, Object?> toJson() => <String, Object?>{
    'schema': schema,
    'input': input,
    'kind': kind.name,
    'displayTarget': displayTarget,
    'registrableDomain': registrableDomain,
    'score': score,
    'verdict': verdict.name,
    'engineVersion': engineVersion,
    'rulesetVersion': rulesetVersion,
  };

  factory CheckReport.fromJson(Map<String, Object?> json) =>
      throw UnimplementedError('Implemented in M1-01');
}

final class QuishEngine {
  const QuishEngine({this.lists = UserLists.empty});

  final UserLists lists;

  /// Never throws. Deterministic. Input is truncated to 4096 UTF-16 code units.
  CheckReport analyze(String input) {
    return CheckReport(
      input: input,
      kind: PayloadKind.text,
      findings: const [
        Finding(
          ruleId: 'TXT-PLAIN',
          severity: Severity.info,
          weight: 0,
          title: 'Plain text',
          explanation: 'Input was classified as plain text.',
          suppressible: true,
        ),
      ],
      score: 0,
      verdict: Verdict.noFlags,
      engineVersion: engineVersion,
      rulesetVersion: rulesetVersion,
    );
  }
}
