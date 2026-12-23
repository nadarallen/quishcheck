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
  const _UrlBrandInSubdomainRule(),
  const _UrlBrandInPathRule(),
]);

final class _BrandCatalog {
  _BrandCatalog._({
    required this.officialDomains,
    required this.officialSkeletons,
    required this.officialLabels,
    required this.brandKeywordRegex,
  });

  static final _BrandCatalog instance = _build();

  final Set<String> officialDomains;
  final Map<String, String> officialSkeletons;
  final List<({String label, String domain})> officialLabels;
  final RegExp brandKeywordRegex;

  static const _genericIdParts = {
    'bank',
    'of',
    'india',
    'indian',
    'central',
    'overseas',
    'first',
    'union',
    'income',
    'tax',
    'seva',
    'blue',
    'dart',
    'pay',
  };

  static const _noisyDomainLabels = {
    'live',
    'office',
    'yes',
    'federal',
    'youtu',
  };

  static _BrandCatalog _build() {
    final domains = <String>{};
    final skeletons = <String, String>{};
    final labels = <({String label, String domain})>[];
    final seenLabelPairs = <String>{};
    final keywords = <String>{};

    for (final line in brandsData.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      final parts = trimmed.split('\t');
      if (parts.length < 3) continue;
      final id = parts[0];
      final domList = parts[2].split(',').where((d) => d.isNotEmpty);

      for (final part in id.split('-')) {
        if (part.length >= 3 && !_genericIdParts.contains(part)) {
          keywords.add(part);
        }
      }

      for (final dom in domList) {
        domains.add(dom);
        skeletons.putIfAbsent(Confusables.skeleton(dom), () => dom);

        final regLabel = dom.split('.').first;
        if (seenLabelPairs.add('$regLabel\t$dom')) {
          labels.add((label: regLabel, domain: dom));
        }
        if (regLabel.length >= 3 && !_noisyDomainLabels.contains(regLabel)) {
          keywords.add(regLabel);
        }
      }
    }

    final sortedKeywords = keywords.toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    final pattern = sortedKeywords.map(RegExp.escape).join('|');
    final kwRegex = RegExp('(?<![a-z0-9])(?:$pattern)(?![a-z0-9])');

    return _BrandCatalog._(
      officialDomains: domains,
      officialSkeletons: skeletons,
      officialLabels: labels,
      brandKeywordRegex: kwRegex,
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

    final catalog = _BrandCatalog.instance;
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

    final catalog = _BrandCatalog.instance;
    if (catalog.officialDomains.contains(reg)) return const [];

    final candidateLabel = reg.split('.').first;
    if (candidateLabel.startsWith('xn--')) return const [];

    for (final brand in catalog.officialLabels) {
      if (candidateLabel == brand.label) {
        return [ruleCatalog[id]!.toFinding(evidence: '$reg ~ ${brand.domain}')];
      }

      // Skip distance-1 fuzzy matching on 1-2 character short domains such as
      // `x.com`, `t.me`, or `g.co` to avoid matching arbitrary 1-2 char labels.
      if (candidateLabel.length < 3 || brand.label.length < 3) continue;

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

final class _UrlBrandInSubdomainRule implements Rule {
  const _UrlBrandInSubdomainRule();

  @override
  String get id => 'URL-BRAND-IN-SUBDOMAIN';

  @override
  Iterable<Finding> evaluate(RuleContext context) {
    final url = context.url;
    if (url == null || url.subdomainLabels.isEmpty) return const [];
    final catalog = _BrandCatalog.instance;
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
    final catalog = _BrandCatalog.instance;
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
