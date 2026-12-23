import '../model/report.dart';
import '../psl.dart';
import '../url/ip_literal.dart';

final _explicitSchemeRe = RegExp(
  r'^(?:(?:https?|ftp|ftps|javascript|data|file|vbscript|intent):|[a-z][a-z0-9+.-]*://)',
);

final _whitespaceRe = RegExp(r'\s');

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
      (schemeText.startsWith('intent:') &&
          (schemeText.contains('upi') || schemeText.contains('pay')))) {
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
  final colonIdx = host.lastIndexOf(':');
  if (colonIdx != -1) {
    final portStr = host.substring(colonIdx + 1);
    if (portStr.isEmpty || int.tryParse(portStr) == null) return false;
    hasPathOrPort = true;
    host = host.substring(0, colonIdx);
  }

  // `local@host` reads as an email only when the local part is not a
  // password (`:`) or itself a domain name, and the host is not an IP;
  // those are the userinfo tricks EN-2 must still see as URLs.
  final hostIsIp = host.split('.').length == 4 && IpLiteral.parse(host) != null;
  if (atIdx != -1 && !hasPathOrPort) {
    final localIsHost =
        local.contains('.') &&
        (hasKnownPublicSuffix?.call(local) ?? Psl.hasKnownSuffix(local));
    if (!local.contains(':') && !localIsHost && !hostIsIp) return false;
  }

  if (!host.contains('.')) return false;
  if (host.startsWith('.') || host.endsWith('.')) return false;

  if (hostIsIp) return true;

  if (hasKnownPublicSuffix != null) {
    return hasKnownPublicSuffix(host);
  }

  return Psl.hasKnownSuffix(host);
}
