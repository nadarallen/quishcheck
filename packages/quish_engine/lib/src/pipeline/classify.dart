import '../model/report.dart';
import '../psl.dart';
import '../url/ip_literal.dart';
import 'intent.dart';

final _explicitSchemeRe = RegExp(
  r'^(?:(?:https?|ftp|ftps|javascript|data|file|vbscript|intent):|[a-z][a-z0-9+.-]*://)',
);

final _whitespaceRe = RegExp(r'\s');

final _queryOrFragmentRe = RegExp(r'[?#]');

final _letterRe = RegExp(r'\p{L}', unicode: true);

final _tabCrLfRe = RegExp(r'[\t\n\r]');

PayloadKind classifyPayload(
  String sanitized, {
  bool Function(String host)? hasKnownPublicSuffix,
}) {
  if (sanitized.isEmpty) return PayloadKind.text;
  final lower = sanitized.toLowerCase();
  final schemeText = lower.replaceAll(_tabCrLfRe, '');

  if (schemeText == 'upi://pay' ||
      schemeText.startsWith('upi://pay?') ||
      schemeText.startsWith('upi://pay/')) {
    return PayloadKind.upi;
  }

  if (schemeText.startsWith('upi://') ||
      schemeText.startsWith('tez:') ||
      schemeText.startsWith('phonepe:') ||
      schemeText.startsWith('paytmmp:') ||
      (schemeText.startsWith('intent:') && _isPaymentIntent(schemeText))) {
    return PayloadKind.paymentDeepLink;
  }

  if (schemeText.startsWith('sms:') || schemeText.startsWith('smsto:')) {
    return PayloadKind.sms;
  }

  if (schemeText.startsWith('tel:')) {
    return PayloadKind.tel;
  }

  if (schemeText.startsWith('mailto:')) {
    return PayloadKind.email;
  }

  if (schemeText.startsWith('wifi:')) {
    return PayloadKind.wifi;
  }

  if (_explicitSchemeRe.hasMatch(schemeText)) {
    return PayloadKind.url;
  }

  if (_looksLikeBareUrl(lower, hasKnownPublicSuffix)) {
    return PayloadKind.url;
  }

  return PayloadKind.text;
}

/// A payment intent has a UPI or payment-app scheme or package (contract 1.4).
/// `scheme=http(s)` and blockless intents are never payment intents, whatever
/// the package says; they are analysed as URLs or dangerous schemes.
bool _isPaymentIntent(String lowerIntent) {
  final params = parseIntentParams(lowerIntent);
  // No block, or an http(s) target: never let a package name downgrade it.
  if (!params.hasBlock) return false;
  // Several blocks are ambiguous (apps may read a later one): never a payment.
  if ('#intent;'.allMatches(lowerIntent).length > 1) return false;
  final scheme = params.scheme;
  if (scheme == 'http' || scheme == 'https') return false;
  final package = params.package ?? '';
  return const {'upi', 'tez', 'phonepe', 'paytmmp'}.contains(scheme) ||
      const ['upi', 'pay', 'paisa', 'bhim', 'phonepe'].any(package.contains);
}

bool _looksLikeBareUrl(
  String lower,
  bool Function(String host)? hasKnownPublicSuffix,
) {
  if (_whitespaceRe.hasMatch(lower)) return false;

  // Strip path, query, fragment.
  var authority = lower;
  var hasPathOrPort = false;
  for (final sep in const ['/', '\\', '?', '#']) {
    final idx = authority.indexOf(sep);
    if (idx != -1) {
      hasPathOrPort = true;
      authority = authority.substring(0, idx);
    }
  }
  if (authority.isEmpty) return false;
  final path = lower
      .substring(authority.length)
      .split(_queryOrFragmentRe)
      .first;

  // Strip userinfo if present; bare `local@domain` without path or port is an email.
  final atIdx = authority.lastIndexOf('@');
  var local = '';
  if (atIdx != -1) {
    local = authority.substring(0, atIdx);
    authority = authority.substring(atIdx + 1);
  }
  if (authority.isEmpty) return false;

  // Strip port if present.
  var host = authority;
  if (authority.startsWith('[')) {
    final closeIdx = authority.indexOf(']');
    if (closeIdx == -1) return false;
    final tail = authority.substring(closeIdx + 1);
    if (tail.isNotEmpty) {
      if (!tail.startsWith(':')) return false;
      final portStr = tail.substring(1);
      if (portStr.isEmpty || int.tryParse(portStr) == null) return false;
      hasPathOrPort = true;
    }
    host = authority.substring(0, closeIdx + 1);
  } else {
    final colonIdx = host.lastIndexOf(':');
    if (colonIdx != -1) {
      final portStr = host.substring(colonIdx + 1);
      if (portStr.isEmpty || int.tryParse(portStr) == null) return false;
      hasPathOrPort = true;
      host = host.substring(0, colonIdx);
    }
  }

  final isBracketedIpv6 =
      host.startsWith('[') &&
      host.endsWith(']') &&
      IpLiteral.parse(host) != null;
  final isDottedQuadIp =
      host.split('.').length == 4 && IpLiteral.parse(host) != null;
  final isOtherIp =
      !isBracketedIpv6 &&
      !isDottedQuadIp &&
      // `24/7` or `2024/01` is not an address: a short or integer IP form
      // needs a letter in its path, unless it sits behind a userinfo `@`.
      (atIdx != -1 || _letterRe.hasMatch(path)) &&
      IpLiteral.parse(host) != null;
  final hostIsIp = isBracketedIpv6 || isDottedQuadIp || isOtherIp;

  // `local@host` reads as an email only when the local part is not a
  // password (`:`) or itself a domain name, and the host is not an IP;
  // those are the userinfo tricks EN-2 must still see as URLs.
  if (atIdx != -1 && !hasPathOrPort) {
    final localIsHost =
        local.contains('.') &&
        (hasKnownPublicSuffix?.call(local) ?? Psl.hasKnownSuffix(local));
    if (!local.contains(':') && !localIsHost && !hostIsIp) return false;
  }

  if (hostIsIp) return true;

  if (!host.contains('.')) return false;
  if (host.startsWith('.') || host.endsWith('.')) return false;

  if (hasKnownPublicSuffix != null) {
    return hasKnownPublicSuffix(host);
  }

  return Psl.hasKnownSuffix(host);
}
