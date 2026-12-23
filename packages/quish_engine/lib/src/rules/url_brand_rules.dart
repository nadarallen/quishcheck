import '../data/brands_data.g.dart';
import '../data/risky_tlds_data.g.dart';
import '../data/shorteners_data.g.dart';
import '../idna/idna.dart';
import '../model/report.dart';
import '../text/confusables.dart';
import '../text/damerau.dart';
import '../text/scripts.dart';
import 'catalog.dart';
import 'rule.dart';

final List<Rule> urlBrandRules = List<Rule>.unmodifiable(<Rule>[
  const _UrlIdnPunycodeRule(),
  const _UrlIdnMixedScriptRule(),
  const _UrlConfusableBrandRule(),
  const _UrlShortenerRule(),
  const _UrlTldRiskyRule(),
  const _UrlTyposquatRule(),
  const _UrlBrandOtherDomainRule(),
  const _UrlBrandInSubdomainRule(),
  const _UrlBrandInPathRule(),
]);

final class BrandCatalog {
  BrandCatalog._({
    required this.officialDomains,
    required this.officialSkeletons,
    required this.officialLabels,
    required this.officialLabelSet,
    required this.keywordOfficialDomains,
    required this.payeeTermTokens,
    required this.brandKeywordRegex,
    required this.payeeTermRegex,
  });

  static final BrandCatalog instance = fromData(brandsData);

  final Set<String> officialDomains;
  final Map<String, String> officialSkeletons;
  final List<({String label, String domain})> officialLabels;
  final Set<String> officialLabelSet;
  final Map<String, Set<String>> keywordOfficialDomains;
  final RegExp brandKeywordRegex;

  /// Brand keywords and official names, each with the tokens that a payee VPA
  /// of that brand may contain.
  final Map<String, Set<String>> payeeTermTokens;
  final RegExp payeeTermRegex;

  /// Builds a catalog from generated brand rows (tab-separated).
  static BrandCatalog fromData(String data) {
    final domains = <String>{};
    final skeletons = <String, String>{};
    final labels = <({String label, String domain})>[];
    final labelSet = <String>{};
    final seenLabelPairs = <String>{};
    final keywords = <String>{};
    final keywordOfficials = <String, Set<String>>{};
    final termTokens = <String, Set<String>>{};

    for (final line in data.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      final parts = trimmed.split('\t');
      if (parts.length < 4) continue;
      final domList = parts[2].split(',').where((d) => d.isNotEmpty).toList();
      final kwList = parts[3].split(',').where((k) => k.isNotEmpty).toList();
      final upiList = parts.length > 4
          ? parts[4].split(',').where((t) => t.isNotEmpty).toList()
          : const <String>[];
      final effectiveTokens = upiList.isNotEmpty ? upiList : kwList;
      final nameList = parts.length > 5
          ? parts[5].split(',').where((n) => n.isNotEmpty)
          : const <String>[];
      for (final term in [...kwList, ...nameList]) {
        termTokens.putIfAbsent(term, () => <String>{}).addAll(effectiveTokens);
      }

      for (final kw in kwList) {
        keywords.add(kw);
        keywordOfficials.putIfAbsent(kw, () => <String>{}).addAll(domList);
      }

      for (final dom in domList) {
        domains.add(dom);
        skeletons.putIfAbsent(Confusables.skeleton(dom), () => dom);

        final regLabel = dom.split('.').first;
        labelSet.add(regLabel);
        if (seenLabelPairs.add('$regLabel\t$dom')) {
          labels.add((label: regLabel, domain: dom));
        }
      }
    }

    String alternation(Iterable<String> words) {
      final sorted = words.toList()
        ..sort((a, b) => b.length.compareTo(a.length));
      return sorted.map(RegExp.escape).join('|');
    }

    final kwRegex = RegExp(
      '(?<![a-z0-9])(?:${alternation(keywords)})(?![a-z0-9])',
    );
    // Payee names may hold accented letters, which are part of a word.
    const wordChar = r'[a-z0-9\u00C0-\u024F]';
    final termRegex = RegExp(
      '(?<!$wordChar)(?:${alternation(termTokens.keys)})(?!$wordChar)',
    );

    return BrandCatalog._(
      officialDomains: domains,
      officialSkeletons: skeletons,
      officialLabels: labels,
      officialLabelSet: labelSet,
      keywordOfficialDomains: keywordOfficials,
      payeeTermTokens: termTokens,
      brandKeywordRegex: kwRegex,
      payeeTermRegex: termRegex,
    );
  }
}

final class _UrlIdnPunycodeRule implements Rule {
  const _UrlIdnPunycodeRule();

  @override
  String get id => 'URL-IDN-PUNYCODE';

  @override
  Iterable<Finding> evaluate(RuleContext context) {
    final url = context.url;
    if (url == null || !url.hasPunycode) return const [];
    final evidence = url.hasUndecodablePunycode
        ? 'undecodable'
        : url.punycodeLabels.join(', ');
    return [ruleCatalog[id]!.toFinding(evidence: evidence)];
  }
}

final class _UrlIdnMixedScriptRule implements Rule {
  const _UrlIdnMixedScriptRule();

  @override
  String get id => 'URL-IDN-MIXED-SCRIPT';

  @override
  Iterable<Finding> evaluate(RuleContext context) {
    final url = context.url;
    if (url == null || url.unicodeHost.isEmpty) return const [];
    for (final label in url.unicodeHost.split('.')) {
      if (hasMixedScripts(label)) {
        return [ruleCatalog[id]!.toFinding(evidence: label)];
      }
    }
    return const [];
  }
}

final class _UrlConfusableBrandRule implements Rule {
  const _UrlConfusableBrandRule();

  @override
  String get id => 'URL-CONFUSABLE-BRAND';

  @override
  Iterable<Finding> evaluate(RuleContext context) {
    final url = context.url;
    final reg = url?.registrableDomain;
    if (url == null || reg == null) return const [];

    final catalog = BrandCatalog.instance;
    if (catalog.officialDomains.contains(reg)) return const [];

    final regLabelCount = reg.split('.').length;
    final unicodeLabels = url.rawUnicodeHost.split('.');
    if (unicodeLabels.length < regLabelCount) return const [];
    final unicodeReg = unicodeLabels
        .sublist(unicodeLabels.length - regLabelCount)
        .join('.');

    final hostSkeleton = Confusables.skeleton(unicodeReg);
    final matchedOfficial = catalog.officialSkeletons[hostSkeleton];
    if (matchedOfficial == null) return const [];

    return [
      ruleCatalog[id]!.toFinding(evidence: '$unicodeReg -> $matchedOfficial'),
    ];
  }
}

final class _UrlShortenerRule implements Rule {
  const _UrlShortenerRule();

  static final Set<String> _shorteners = _parseSet(shortenersData);

  static Set<String> _parseSet(String raw) =>
      raw.split('\n').map((s) => s.trim()).where((s) => s.isNotEmpty).toSet();

  @override
  String get id => 'URL-SHORTENER';

  @override
  Iterable<Finding> evaluate(RuleContext context) {
    final reg = context.url?.registrableDomain;
    if (reg == null || !_shorteners.contains(reg)) return const [];
    return [ruleCatalog[id]!.toFinding(evidence: reg)];
  }
}

final class _UrlTldRiskyRule implements Rule {
  const _UrlTldRiskyRule();

  static final Set<String> _riskyTlds = _parseSet(riskyTldsData);

  static Set<String> _parseSet(String raw) =>
      raw.split('\n').map((s) => s.trim()).where((s) => s.isNotEmpty).toSet();

  @override
  String get id => 'URL-TLD-RISKY';

  @override
  Iterable<Finding> evaluate(RuleContext context) {
    final suffix = context.url?.publicSuffix;
    if (suffix == null || !_riskyTlds.contains(suffix)) return const [];
    return [ruleCatalog[id]!.toFinding(evidence: '.$suffix')];
  }
}

final class _UrlTyposquatRule implements Rule {
  const _UrlTyposquatRule();

  @override
  String get id => 'URL-TYPOSQUAT';

  @override
  Iterable<Finding> evaluate(RuleContext context) {
    final reg = context.url?.registrableDomain;
    if (reg == null) return const [];

    final catalog = BrandCatalog.instance;
    if (catalog.officialDomains.contains(reg) ||
        _UrlShortenerRule._shorteners.contains(reg)) {
      return const [];
    }

    final candidateLabel = reg.split('.').first;
    if (candidateLabel.startsWith('xn--')) return const [];
    if (catalog.officialLabelSet.contains(candidateLabel) ||
        catalog.keywordOfficialDomains.containsKey(candidateLabel)) {
      return const [];
    }

    for (final brand in catalog.officialLabels) {
      final maxDist = (candidateLabel.length < 5 || brand.label.length < 5)
          ? 1
          : 2;
      final dist = damerauOsaDistance(
        candidateLabel,
        brand.label,
        maxDistance: maxDist,
      );
      if (dist <= maxDist) {
        return [ruleCatalog[id]!.toFinding(evidence: '$reg ~ ${brand.domain}')];
      }
    }
    return const [];
  }
}

final class _UrlBrandOtherDomainRule implements Rule {
  const _UrlBrandOtherDomainRule();

  @override
  String get id => 'URL-BRAND-OTHER-DOMAIN';

  @override
  Iterable<Finding> evaluate(RuleContext context) {
    final reg = context.url?.registrableDomain;
    if (reg == null) return const [];
    if (_UrlShortenerRule._shorteners.contains(reg)) return const [];

    final firstLabel = reg.split('.').first;
    final officialForBrand =
        BrandCatalog.instance.keywordOfficialDomains[firstLabel];
    if (officialForBrand == null || officialForBrand.contains(reg)) {
      return const [];
    }
    return [ruleCatalog[id]!.toFinding(evidence: reg)];
  }
}

final class _UrlBrandInSubdomainRule implements Rule {
  const _UrlBrandInSubdomainRule();

  @override
  String get id => 'URL-BRAND-IN-SUBDOMAIN';

  @override
  Iterable<Finding> evaluate(RuleContext context) {
    final url = context.url;
    if (url == null || url.subdomainLabels.isEmpty) return const [];
    final catalog = BrandCatalog.instance;
    if (url.registrableDomain != null &&
        catalog.officialDomains.contains(url.registrableDomain)) {
      return const [];
    }

    final subText = Idna.asciiLower(url.subdomainLabels.join('.'));
    final match = catalog.brandKeywordRegex.firstMatch(subText);
    if (match == null) return const [];
    return [ruleCatalog[id]!.toFinding(evidence: match.group(0))];
  }
}

final class _UrlBrandInPathRule implements Rule {
  const _UrlBrandInPathRule();

  @override
  String get id => 'URL-BRAND-IN-PATH';

  @override
  Iterable<Finding> evaluate(RuleContext context) {
    final url = context.url;
    if (url == null || (url.path.isEmpty && url.query.isEmpty)) {
      return const [];
    }
    if (url.scheme == 'javascript' ||
        url.scheme == 'data' ||
        url.scheme == 'vbscript') {
      return const [];
    }
    final catalog = BrandCatalog.instance;
    if (url.registrableDomain != null &&
        catalog.officialDomains.contains(url.registrableDomain)) {
      return const [];
    }

    final pathAndQuery = Idna.asciiLower('${url.path} ${url.query}');
    final match = catalog.brandKeywordRegex.firstMatch(pathAndQuery);
    if (match == null) return const [];
    return [ruleCatalog[id]!.toFinding(evidence: match.group(0))];
  }
}
