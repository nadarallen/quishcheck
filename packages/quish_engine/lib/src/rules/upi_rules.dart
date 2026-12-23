import '../data/lure_keywords_data.g.dart';
import '../data/upi_handles_data.g.dart';
import '../idna/idna.dart';
import '../model/report.dart';
import '../normalize.dart';
import 'catalog.dart';
import 'rule.dart';
import 'url_brand_rules.dart';

final List<Rule> upiRules = List<Rule>.unmodifiable(<Rule>[
  const _UpiMalformedRule(),
  const _UpiDuplicateParamRule(),
  const _UpiAmountPrefilledRule(),
  const _UpiLureNoteRule(),
  const _UpiBrandMismatchRule(),
  const _UpiUnknownHandleRule(),
  const _UpiPersonalVpaRule(),
  const _UpiNonInrRule(),
]);

final class _UpiMalformedRule implements Rule {
  const _UpiMalformedRule();

  @override
  String get id => 'UPI-MALFORMED';

  @override
  Iterable<Finding> evaluate(RuleContext context) {
    final upi = context.upi;
    if (upi == null) return const [];
    final pa = upi.payment.payeeVpa;
    if (pa == null) {
      return [ruleCatalog[id]!.toFinding(evidence: 'missing pa')];
    }
    if (!isValidVpa(pa)) {
      return [ruleCatalog[id]!.toFinding(evidence: pa)];
    }
    if (upi.isMalformed) {
      return [ruleCatalog[id]!.toFinding(evidence: 'invalid query')];
    }
    return const [];
  }
}

final class _UpiDuplicateParamRule implements Rule {
  const _UpiDuplicateParamRule();

  @override
  String get id => 'UPI-DUPLICATE-PARAM';

  @override
  Iterable<Finding> evaluate(RuleContext context) {
    final dups = context.upi?.payment.duplicateKeys;
    if (dups == null || dups.isEmpty) return const [];
    return [ruleCatalog[id]!.toFinding(evidence: dups.join(', '))];
  }
}

final class _UpiAmountPrefilledRule implements Rule {
  const _UpiAmountPrefilledRule();

  @override
  String get id => 'UPI-AMOUNT-PREFILLED';

  @override
  Iterable<Finding> evaluate(RuleContext context) {
    final am = context.upi?.payment.amount;
    if (am == null || am.isEmpty) return const [];
    return [ruleCatalog[id]!.toFinding(evidence: am)];
  }
}

final class _UpiLureNoteRule implements Rule {
  const _UpiLureNoteRule();

  static final RegExp _lureRegex = _buildLureRegex();
  static final RegExp _whitespaceRe = RegExp(r'\s+');

  static RegExp _buildLureRegex() {
    final words =
        upiLureKeywordsData
            .split('\n')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList()
          ..sort((a, b) => b.length.compareTo(a.length));
    // Digits and punctuation end a word (`cashback2000`), and a phrase may be
    // joined by `_`, `-` or `.` (`electricity_bill`).
    final pattern = words
        .map((w) => w.split(' ').map(RegExp.escape).join(r'[\s._-]+'))
        .join('|');
    return RegExp('(?<![a-z])(?:$pattern)(?![a-z])');
  }

  @override
  String get id => 'UPI-LURE-NOTE';

  @override
  Iterable<Finding> evaluate(RuleContext context) {
    final payment = context.upi?.payment;
    if (payment == null) return const [];
    final text = '${payment.payeeName ?? ''} ${payment.note ?? ''}'
        .replaceAll(_whitespaceRe, ' ')
        .trim();
    if (text.isEmpty) return const [];

    final matches = _lureRegex
        .allMatches(Idna.asciiLower(text))
        .map((m) => m.group(0)!)
        .toSet()
        .toList();
    if (matches.isEmpty) return const [];
    return [ruleCatalog[id]!.toFinding(evidence: matches.take(3).join(', '))];
  }
}

final class _UpiBrandMismatchRule implements Rule {
  const _UpiBrandMismatchRule();

  static final RegExp _letterRe = RegExp('[a-z]');

  /// [token] must stand as a word in the VPA local part. Tokens of five or
  /// more characters may also start a longer word (`amazonpay`); shorter ones
  /// may not, so `lic` does not match `republic` or `licence`.
  static bool _hasToken(String local, String token) {
    bool isLetter(int i) =>
        i >= 0 && i < local.length && _letterRe.hasMatch(local[i]);
    for (
      var i = local.indexOf(token);
      i != -1;
      i = local.indexOf(token, i + 1)
    ) {
      if (!isLetter(i - 1) &&
          (token.length >= 5 || !isLetter(i + token.length))) {
        return true;
      }
    }
    return false;
  }

  @override
  String get id => 'UPI-BRAND-MISMATCH';

  @override
  Iterable<Finding> evaluate(RuleContext context) {
    final payment = context.upi?.payment;
    final pn = payment?.payeeName;
    final pa = payment?.payeeVpa;
    if (pn == null || pn.isEmpty || pa == null || !isValidVpa(pa)) {
      return const [];
    }

    final atIdx = pa.indexOf('@');
    if (atIdx <= 0) return const [];
    final localLower = Idna.asciiLower(pa.substring(0, atIdx));

    final catalog = BrandCatalog.instance;
    final name = Idna.asciiLower(pn).replaceAll(RegExp(r'\s+'), ' ');
    for (final match in catalog.payeeTermRegex.allMatches(name)) {
      final term = match.group(0)!;
      final tokens = catalog.payeeTermTokens[term];
      if (tokens == null || tokens.isEmpty) continue;
      final hasMatch = tokens.any((t) => _hasToken(localLower, t));
      if (!hasMatch) {
        return [
          ruleCatalog[id]!.toFinding(
            evidence: '$term vs ${Idna.asciiLower(pa)}',
          ),
        ];
      }
    }
    return const [];
  }
}

final class _UpiUnknownHandleRule implements Rule {
  const _UpiUnknownHandleRule();

  static final Set<String> _knownHandles = upiHandlesData
      .split('\n')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toSet();

  @override
  String get id => 'UPI-UNKNOWN-HANDLE';

  @override
  Iterable<Finding> evaluate(RuleContext context) {
    final payment = context.upi?.payment;
    final pa = payment?.payeeVpa;
    final handle = payment?.handle;
    if (pa == null || handle == null || !isValidVpa(pa)) return const [];
    if (_knownHandles.contains(handle)) return const [];
    return [ruleCatalog[id]!.toFinding(evidence: '@$handle')];
  }
}

final class _UpiPersonalVpaRule implements Rule {
  const _UpiPersonalVpaRule();

  static final RegExp _tenDigitMobileRe = RegExp(r'^\d{10}$');

  @override
  String get id => 'UPI-PERSONAL-VPA';

  @override
  Iterable<Finding> evaluate(RuleContext context) {
    final pa = context.upi?.payment.payeeVpa;
    if (pa == null || !isValidVpa(pa)) return const [];
    final atIdx = pa.indexOf('@');
    if (atIdx <= 0) return const [];
    final local = pa.substring(0, atIdx);
    if (!_tenDigitMobileRe.hasMatch(local)) return const [];
    return [ruleCatalog[id]!.toFinding(evidence: local)];
  }
}

final class _UpiNonInrRule implements Rule {
  const _UpiNonInrRule();

  @override
  String get id => 'UPI-NON-INR';

  @override
  Iterable<Finding> evaluate(RuleContext context) {
    final cu = context.upi?.payment.currency;
    if (cu == null || cu.isEmpty) return const [];
    if (Idna.asciiLower(cu) == 'inr') return const [];
    return [ruleCatalog[id]!.toFinding(evidence: cu)];
  }
}
