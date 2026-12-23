import '../idna/idna.dart';
import '../idna/punycode.dart';
import '../psl.dart';
import '../text/host_normalize.dart';
import 'ip_literal.dart';

final class ParsedUrl {
  const ParsedUrl({
    required this.scheme,
    required this.schemeAssumed,
    required this.hadBackslash,
    required this.hasUserinfo,
    required this.userinfo,
    required this.rawHost,
    required this.hasEncodedHost,
    required this.asciiHost,
    required this.unicodeHost,
    required this.rawUnicodeHost,
    required this.hasPunycode,
    required this.hasUndecodablePunycode,
    required this.punycodeLabels,
    required this.port,
    required this.ipLiteral,
    required this.registrableDomain,
    required this.publicSuffix,
    required this.labelsLeftOfRegistrable,
    required this.subdomainLabels,
    required this.path,
    required this.query,
    required this.fragment,
  });

  final String scheme;
  final bool schemeAssumed;
  final bool hadBackslash;
  final bool hasUserinfo;
  final String? userinfo;
  final String rawHost;
  final bool hasEncodedHost;
  final String asciiHost;
  final String unicodeHost;
  final String rawUnicodeHost;
  final bool hasPunycode;
  final bool hasUndecodablePunycode;
  final List<String> punycodeLabels;
  final int? port;
  final String? ipLiteral;
  final String? registrableDomain;
  final String? publicSuffix;
  final int labelsLeftOfRegistrable;
  final List<String> subdomainLabels;
  final String path;
  final String query;
  final String fragment;

  static final _knownSchemeRe = RegExp(
    r'^(https?|ftp|ftps|javascript|data|file|vbscript|intent):(.*)$',
    caseSensitive: false,
  );
  static final _genericSchemeRe = RegExp(r'^([a-zA-Z][a-zA-Z0-9+.-]*)://(.*)$');
  static const _specialSchemes = {'http', 'https', 'ws', 'wss', 'ftp', 'ftps'};
  static const _nonAuthoritySchemes = {'javascript', 'data', 'vbscript'};

  static ParsedUrl? tryParse(String input) {
    final trimmed = _stripUrlTabCrLf(input.trim());
    if (trimmed.isEmpty) return null;

    var scheme = 'https';
    var schemeAssumed = true;
    var rest = trimmed;

    final genericMatch = _genericSchemeRe.firstMatch(trimmed);
    final knownMatch = _knownSchemeRe.firstMatch(trimmed);
    if (knownMatch != null) {
      scheme = Idna.asciiLower(knownMatch.group(1)!);
      schemeAssumed = false;
      rest = knownMatch.group(2)!;
    } else if (genericMatch != null) {
      scheme = Idna.asciiLower(genericMatch.group(1)!);
      schemeAssumed = false;
      rest = genericMatch.group(2)!;
    }

    if (_nonAuthoritySchemes.contains(scheme) ||
        (scheme == 'intent' && !rest.startsWith('//'))) {
      return ParsedUrl(
        scheme: scheme,
        schemeAssumed: false,
        hadBackslash: false,
        hasUserinfo: false,
        userinfo: null,
        rawHost: '',
        hasEncodedHost: false,
        asciiHost: '',
        unicodeHost: '',
        rawUnicodeHost: '',
        hasPunycode: false,
        hasUndecodablePunycode: false,
        punycodeLabels: const [],
        port: null,
        ipLiteral: null,
        registrableDomain: null,
        publicSuffix: null,
        labelsLeftOfRegistrable: 0,
        subdomainLabels: const [],
        path: rest,
        query: '',
        fragment: '',
      );
    }

    final hadBackslash = rest.contains('\\');
    final isSpecial = schemeAssumed || _specialSchemes.contains(scheme);

    // Detect `host\@evil.example` before backslash-to-slash conversion so
    // URL-USERINFO catches deceptive `\@` tricks even when the real host wins.
    final preSlashAuthority = _beforeAnyDelimiter(
      _stripLeadingAuthoritySlashes(rest, isSpecial: isSpecial),
      const ['/', '?', '#'],
    );
    final backslashAtTrick =
        preSlashAuthority.contains('\\') && preSlashAuthority.contains('@');

    final normalizedRest = isSpecial ? rest.replaceAll('\\', '/') : rest;
    final afterSlashes = _stripLeadingAuthoritySlashes(
      normalizedRest,
      isSpecial: isSpecial,
    );

    if (scheme == 'file' && afterSlashes.startsWith('/')) {
      return ParsedUrl(
        scheme: scheme,
        schemeAssumed: false,
        hadBackslash: hadBackslash,
        hasUserinfo: false,
        userinfo: null,
        rawHost: '',
        hasEncodedHost: false,
        asciiHost: '',
        unicodeHost: '',
        rawUnicodeHost: '',
        hasPunycode: false,
        hasUndecodablePunycode: false,
        punycodeLabels: const [],
        port: null,
        ipLiteral: null,
        registrableDomain: null,
        publicSuffix: null,
        labelsLeftOfRegistrable: 0,
        subdomainLabels: const [],
        path: afterSlashes,
        query: '',
        fragment: '',
      );
    }

    final split = _splitAuthorityAndSuffix(afterSlashes);
    final authority = split.authority;
    if (authority.isEmpty) {
      if (scheme == 'file' || scheme == 'intent') {
        return ParsedUrl(
          scheme: scheme,
          schemeAssumed: false,
          hadBackslash: hadBackslash,
          hasUserinfo: false,
          userinfo: null,
          rawHost: '',
          hasEncodedHost: false,
          asciiHost: '',
          unicodeHost: '',
          rawUnicodeHost: '',
          hasPunycode: false,
          hasUndecodablePunycode: false,
          punycodeLabels: const [],
          port: null,
          ipLiteral: null,
          registrableDomain: null,
          publicSuffix: null,
          labelsLeftOfRegistrable: 0,
          subdomainLabels: const [],
          path: split.path,
          query: split.query,
          fragment: split.fragment,
        );
      }
      return null;
    }

    String? userinfo;
    var hasUserinfo = backslashAtTrick;
    var hostPort = authority;
    final atIdx = authority.lastIndexOf('@');
    if (atIdx != -1) {
      hasUserinfo = true;
      userinfo = authority.substring(0, atIdx);
      hostPort = authority.substring(atIdx + 1);
    } else if (backslashAtTrick) {
      final bsAt = preSlashAuthority.indexOf('@');
      userinfo = preSlashAuthority.substring(bsAt);
    }

    if (hostPort.isEmpty) return null;

    final hostAndPort = _splitHostAndPort(hostPort);
    if (hostAndPort == null) return null;

    final rawHost = hostAndPort.host;
    if (rawHost.isEmpty) return null;

    final hasEncodedHost = rawHost.contains('%');
    final lowerRawHost = Idna.asciiLower(rawHost);
    if (!hasUserinfo && lowerRawHost.contains('%40')) {
      hasUserinfo = true;
      userinfo = rawHost;
    }

    final decodedRawHost = hasEncodedHost
        ? _tryPercentDecode(rawHost) ?? rawHost
        : rawHost;
    final idnaReady = _stripTrailingDot(normalizeIdnaHost(decodedRawHost));
    if (idnaReady.isEmpty) return null;

    final ip = IpLiteral.parse(idnaReady);
    if (ip != null) {
      final formattedHost = ip.contains(':') ? '[$ip]' : ip;
      return ParsedUrl(
        scheme: scheme,
        schemeAssumed: schemeAssumed,
        hadBackslash: hadBackslash,
        hasUserinfo: hasUserinfo,
        userinfo: userinfo,
        rawHost: rawHost,
        hasEncodedHost: hasEncodedHost,
        asciiHost: formattedHost,
        unicodeHost: formattedHost,
        rawUnicodeHost: formattedHost,
        hasPunycode: false,
        hasUndecodablePunycode: false,
        punycodeLabels: const [],
        port: hostAndPort.port,
        ipLiteral: ip,
        registrableDomain: null,
        publicSuffix: null,
        labelsLeftOfRegistrable: 0,
        subdomainLabels: const [],
        path: split.path,
        query: split.query,
        fragment: split.fragment,
      );
    }

    // Reject unbracketed IPv6 or whitespace inside host.
    if (idnaReady.contains(':') ||
        idnaReady.contains('[') ||
        idnaReady.contains(']') ||
        _hasWhitespace(idnaReady)) {
      return null;
    }

    final asciiHost = Idna.toAscii(idnaReady);
    if (!_isValidDomainHost(asciiHost, allowPercent: hasEncodedHost)) {
      return null;
    }

    // A host whose last label is numeric must have parsed as IPv4.
    final hostLabels = asciiHost.split('.');
    if (IpLiteral.isNumericLabel(hostLabels.last)) {
      return null;
    }

    final decoded = Idna.decodeHost(asciiHost);
    final rawUnicodeHost = _decodeHostPreservingCase(idnaReady);
    final psl = Psl.lookup(asciiHost);

    var leftCount = 0;
    var subdomainLabels = const <String>[];
    if (psl.registrableDomain != null) {
      final regCount = psl.registrableDomain!.split('.').length;
      if (hostLabels.length > regCount) {
        leftCount = hostLabels.length - regCount;
        subdomainLabels = List<String>.unmodifiable(
          hostLabels.sublist(0, leftCount),
        );
      }
    }

    return ParsedUrl(
      scheme: scheme,
      schemeAssumed: schemeAssumed,
      hadBackslash: hadBackslash,
      hasUserinfo: hasUserinfo,
      userinfo: userinfo,
      rawHost: rawHost,
      hasEncodedHost: hasEncodedHost,
      asciiHost: asciiHost,
      unicodeHost: decoded.unicodeHost,
      rawUnicodeHost: rawUnicodeHost,
      hasPunycode: decoded.hasPunycode,
      hasUndecodablePunycode: decoded.hasUndecodable,
      punycodeLabels: List<String>.unmodifiable(decoded.punycodeLabels),
      port: hostAndPort.port,
      ipLiteral: null,
      registrableDomain: psl.registrableDomain,
      publicSuffix: psl.publicSuffix,
      labelsLeftOfRegistrable: leftCount,
      subdomainLabels: subdomainLabels,
      path: split.path,
      query: split.query,
      fragment: split.fragment,
    );
  }

  static String _stripUrlTabCrLf(String s) {
    if (!s.contains('\t') && !s.contains('\n') && !s.contains('\r')) {
      return s;
    }
    final out = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      final c = s.codeUnitAt(i);
      if (c == 0x09 || c == 0x0A || c == 0x0D) continue;
      out.writeCharCode(c);
    }
    return out.toString();
  }

  static String _stripLeadingAuthoritySlashes(
    String s, {
    required bool isSpecial,
  }) {
    if (isSpecial) {
      var i = 0;
      while (i < s.length &&
          (s.codeUnitAt(i) == 0x2F || s.codeUnitAt(i) == 0x5C)) {
        i++;
      }
      return s.substring(i);
    }
    if (s.startsWith('//')) {
      return s.substring(2);
    }
    return s;
  }

  static String _beforeAnyDelimiter(String s, List<String> delims) {
    var end = s.length;
    for (final d in delims) {
      final idx = s.indexOf(d);
      if (idx != -1 && idx < end) end = idx;
    }
    return s.substring(0, end);
  }

  static ({String authority, String path, String query, String fragment})
  _splitAuthorityAndSuffix(String s) {
    var authEnd = s.length;
    for (final sep in const ['/', '?', '#']) {
      final idx = s.indexOf(sep);
      if (idx != -1 && idx < authEnd) authEnd = idx;
    }
    final authority = s.substring(0, authEnd);
    var rem = s.substring(authEnd);

    var fragment = '';
    final hashIdx = rem.indexOf('#');
    if (hashIdx != -1) {
      fragment = rem.substring(hashIdx + 1);
      rem = rem.substring(0, hashIdx);
    }

    var query = '';
    final qIdx = rem.indexOf('?');
    if (qIdx != -1) {
      query = rem.substring(qIdx + 1);
      rem = rem.substring(0, qIdx);
    }

    return (authority: authority, path: rem, query: query, fragment: fragment);
  }

  static ({String host, int? port})? _splitHostAndPort(String hostPort) {
    if (hostPort.startsWith('[')) {
      final closeIdx = hostPort.indexOf(']');
      if (closeIdx == -1) return null;
      final host = hostPort.substring(0, closeIdx + 1);
      final tail = hostPort.substring(closeIdx + 1);
      if (tail.isEmpty) return (host: host, port: null);
      if (!tail.startsWith(':')) return null;
      final portStr = tail.substring(1);
      if (portStr.isEmpty) return (host: host, port: null);
      final port = _parsePort(portStr);
      if (port == null) return null;
      return (host: host, port: port);
    }

    final colonIdx = hostPort.indexOf(':');
    if (colonIdx == -1) return (host: hostPort, port: null);
    if (hostPort.indexOf(':', colonIdx + 1) != -1) return null;

    final host = hostPort.substring(0, colonIdx);
    final portStr = hostPort.substring(colonIdx + 1);
    if (portStr.isEmpty) return (host: host, port: null);
    final port = _parsePort(portStr);
    if (port == null) return null;
    return (host: host, port: port);
  }

  static int? _parsePort(String s) {
    for (var i = 0; i < s.length; i++) {
      final c = s.codeUnitAt(i);
      if (c < 0x30 || c > 0x39) return null;
    }
    final port = int.tryParse(s);
    if (port == null || port < 0 || port > 65535) return null;
    return port;
  }

  static String? _tryPercentDecode(String s) {
    try {
      return Uri.decodeComponent(s);
    } on ArgumentError {
      return null;
    } on FormatException {
      return null;
    }
  }

  static String _stripTrailingDot(String host) {
    if (host.length > 1 && host.endsWith('.')) {
      return host.substring(0, host.length - 1);
    }
    return host;
  }

  static bool _hasWhitespace(String s) {
    for (var i = 0; i < s.length; i++) {
      if (s.codeUnitAt(i) <= 0x20) return true;
    }
    return false;
  }

  static bool _isValidDomainHost(String host, {required bool allowPercent}) {
    if (host.isEmpty || host.startsWith('.')) return false;
    final labels = host.split('.');
    for (final label in labels) {
      if (label.isEmpty) return false;
      for (var i = 0; i < label.length; i++) {
        final c = label.codeUnitAt(i);
        if (c <= 0x20 || c >= 0x7F) return false;
        if (!allowPercent && c == 0x25) return false;
      }
    }
    return true;
  }

  static String _decodeHostPreservingCase(String host) {
    final labels = host.split('.');
    final out = <String>[];
    for (final label in labels) {
      final lower = Idna.asciiLower(label);
      if (lower.startsWith('xn--') && lower.length > 4) {
        try {
          final decoded = Punycode.decode(lower.substring(4));
          out.add(decoded.isEmpty || decoded.contains('.') ? label : decoded);
          continue;
        } on PunycodeException {
          out.add(label);
          continue;
        }
      }
      out.add(label);
    }
    return out.join('.');
  }
}
