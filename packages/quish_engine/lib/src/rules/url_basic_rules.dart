import '../data/lure_keywords_data.g.dart';
import '../idna/idna.dart';
import '../model/report.dart';
import 'catalog.dart';
import 'rule.dart';

final List<Rule> urlBasicRules = List<Rule>.unmodifiable(<Rule>[
  const _UrlSchemeDangerousRule(),
  const _UrlSchemeHttpRule(),
  const _UrlHostIpRule(),
  const _UrlUserinfoRule(),
  const _UrlNonStdPortRule(),
  const _UrlEncodedHostRule(),
  const _UrlDeepSubdomainsRule(),
  const _UrlLongHostRule(),
  const _UrlLureKeywordsRule(),
  const _UrlApkDownloadRule(),
]);

final class _UrlSchemeDangerousRule implements Rule {
  const _UrlSchemeDangerousRule();

  static const _dangerousSchemes = {
    'javascript',
    'data',
    'file',
    'vbscript',
    'intent',
  };

  @override
  String get id => 'URL-SCHEME-DANGEROUS';

  @override
  Iterable<Finding> evaluate(RuleContext context) {
    final url = context.url;
    if (url == null) return const [];
    if (_dangerousSchemes.contains(url.scheme)) {
      return [ruleCatalog[id]!.toFinding(evidence: '${url.scheme}:')];
    }
    return const [];
  }
}

final class _UrlSchemeHttpRule implements Rule {
  const _UrlSchemeHttpRule();

  @override
  String get id => 'URL-SCHEME-HTTP';

  @override
  Iterable<Finding> evaluate(RuleContext context) {
    final url = context.url;
    if (url == null || url.schemeAssumed) return const [];
    if (url.scheme == 'http') {
      return [ruleCatalog[id]!.toFinding(evidence: 'http://')];
    }
    return const [];
  }
}

final class _UrlHostIpRule implements Rule {
  const _UrlHostIpRule();

  @override
  String get id => 'URL-HOST-IP';

  @override
  Iterable<Finding> evaluate(RuleContext context) {
    final ip = context.url?.ipLiteral;
    if (ip == null) return const [];
    return [ruleCatalog[id]!.toFinding(evidence: ip)];
  }
}

final class _UrlUserinfoRule implements Rule {
  const _UrlUserinfoRule();

  @override
  String get id => 'URL-USERINFO';

  @override
  Iterable<Finding> evaluate(RuleContext context) {
    final url = context.url;
    if (url == null || !url.hasUserinfo) return const [];
    return [ruleCatalog[id]!.toFinding(evidence: url.userinfo ?? '@')];
  }
}

final class _UrlNonStdPortRule implements Rule {
  const _UrlNonStdPortRule();

  @override
  String get id => 'URL-NONSTD-PORT';

  @override
  Iterable<Finding> evaluate(RuleContext context) {
    final port = context.url?.port;
    if (port == null || port == 80 || port == 443) return const [];
    return [ruleCatalog[id]!.toFinding(evidence: ':$port')];
  }
}

final class _UrlEncodedHostRule implements Rule {
  const _UrlEncodedHostRule();

  @override
  String get id => 'URL-ENCODED-HOST';

  @override
  Iterable<Finding> evaluate(RuleContext context) {
    final url = context.url;
    if (url == null || !url.hasEncodedHost) return const [];
    return [ruleCatalog[id]!.toFinding(evidence: url.rawHost)];
  }
}

final class _UrlDeepSubdomainsRule implements Rule {
  const _UrlDeepSubdomainsRule();

  @override
  String get id => 'URL-DEEP-SUBDOMAINS';

  @override
  Iterable<Finding> evaluate(RuleContext context) {
    final url = context.url;
    if (url == null || url.labelsLeftOfRegistrable < 4) return const [];
    return [
      ruleCatalog[id]!.toFinding(
        evidence: '${url.labelsLeftOfRegistrable} subdomain labels',
      ),
    ];
  }
}

final class _UrlLongHostRule implements Rule {
  const _UrlLongHostRule();

  @override
  String get id => 'URL-LONG-HOST';

  @override
  Iterable<Finding> evaluate(RuleContext context) {
    final url = context.url;
    if (url == null || url.asciiHost.length <= 60) return const [];
    return [
      ruleCatalog[id]!.toFinding(
        evidence: '${url.asciiHost.length} chars: ${url.asciiHost}',
      ),
    ];
  }
}

final class _UrlLureKeywordsRule implements Rule {
  const _UrlLureKeywordsRule();

  static final RegExp _lureRegex = _buildLureRegex();

  static RegExp _buildLureRegex() {
    final words =
        urlLureKeywordsData
            .split('\n')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList()
          ..sort((a, b) => b.length.compareTo(a.length));
    final pattern = words.map(RegExp.escape).join('|');
    return RegExp('(?<![a-z0-9])(?:$pattern)(?![a-z0-9])');
  }

  @override
  String get id => 'URL-LURE-KEYWORDS';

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
    final target = Idna.asciiLower('${url.path} ${url.query}');
    final matches = _lureRegex
        .allMatches(target)
        .map((m) => m.group(0)!)
        .toSet()
        .toList();
    if (matches.isEmpty) return const [];
    return [ruleCatalog[id]!.toFinding(evidence: matches.take(3).join(', '))];
  }
}

final class _UrlApkDownloadRule implements Rule {
  const _UrlApkDownloadRule();

  @override
  String get id => 'URL-APK-DOWNLOAD';

  @override
  Iterable<Finding> evaluate(RuleContext context) {
    final url = context.url;
    if (url == null) return const [];
    if (url.scheme == 'javascript' ||
        url.scheme == 'data' ||
        url.scheme == 'vbscript') {
      return const [];
    }

    final lowerPath = Idna.asciiLower(_safeDecode(url.path));
    if (lowerPath.endsWith('.apk')) {
      return [ruleCatalog[id]!.toFinding(evidence: url.path)];
    }

    if (url.query.isNotEmpty) {
      for (final param in url.query.split('&')) {
        final eq = param.indexOf('=');
        final rawVal = eq == -1 ? param : param.substring(eq + 1);
        final val = Idna.asciiLower(_safeDecode(rawVal).trim());
        if (val.endsWith('.apk')) {
          return [ruleCatalog[id]!.toFinding(evidence: val)];
        }
      }
    }
    return const [];
  }

  static String _safeDecode(String s) {
    if (!s.contains('%')) return s;
    try {
      return Uri.decodeComponent(s);
    } on ArgumentError {
      return s;
    } on FormatException {
      return s;
    }
  }
}
