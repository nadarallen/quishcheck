import '../model/report.dart';

final _explicitSchemeRe = RegExp(
  r'^(?:(?:https?|ftp|ftps|javascript|data|file|vbscript|intent):|[a-z][a-z0-9+.-]*://)',
);

final _whitespaceRe = RegExp(r'\s');

const _fallbackSuffixes = {
  'com',
  'org',
  'net',
  'edu',
  'gov',
  'in',
  'co.in',
  'org.in',
  'net.in',
  'gov.in',
  'ac.in',
  'sbi',
  'bank.in',
  'example',
  'test',
  'invalid',
  'io',
  'co',
  'uk',
  'co.uk',
  'de',
  'jp',
  'xyz',
  'top',
  'info',
  'biz',
  'me',
  'app',
  'dev',
};

PayloadKind classifyPayload(
  String sanitized, {
  bool Function(String host)? hasKnownPublicSuffix,
}) {
  if (sanitized.isEmpty) return PayloadKind.text;
  final lower = sanitized.toLowerCase();

  if (lower == 'upi://pay' ||
      lower.startsWith('upi://pay?') ||
      lower.startsWith('upi://pay/')) {
    return PayloadKind.upi;
  }

  if (lower.startsWith('upi://') ||
      lower.startsWith('tez:') ||
      lower.startsWith('phonepe:') ||
      lower.startsWith('paytmmp:') ||
      (lower.startsWith('intent:') &&
          (lower.contains('upi') || lower.contains('pay')))) {
    return PayloadKind.paymentDeepLink;
  }

  if (lower.startsWith('sms:') || lower.startsWith('smsto:')) {
    return PayloadKind.sms;
  }

  if (lower.startsWith('tel:')) {
    return PayloadKind.tel;
  }

  if (lower.startsWith('mailto:')) {
    return PayloadKind.email;
  }

  if (lower.startsWith('wifi:')) {
    return PayloadKind.wifi;
  }

  if (_explicitSchemeRe.hasMatch(lower)) {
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
  for (final sep in const ['/', '\\', '?', '#']) {
    final idx = authority.indexOf(sep);
    if (idx != -1) {
      authority = authority.substring(0, idx);
    }
  }
  if (authority.isEmpty) return false;

  // Strip userinfo if present.
  final atIdx = authority.lastIndexOf('@');
  if (atIdx != -1) {
    authority = authority.substring(atIdx + 1);
  }
  if (authority.isEmpty) return false;

  // Strip port if present.
  var host = authority;
  final colonIdx = host.lastIndexOf(':');
  if (colonIdx != -1) {
    final portStr = host.substring(colonIdx + 1);
    if (portStr.isEmpty || int.tryParse(portStr) == null) return false;
    host = host.substring(0, colonIdx);
  }

  if (!host.contains('.')) return false;
  if (host.startsWith('.') || host.endsWith('.')) return false;

  if (hasKnownPublicSuffix != null) {
    return hasKnownPublicSuffix(host);
  }

  // Temporary suffix check until M1-04 PSL is wired in.
  final labels = host.split('.');
  if (labels.any((l) => l.isEmpty)) return false;
  if (labels.length >= 3) {
    final two = '${labels[labels.length - 2]}.${labels.last}';
    if (_fallbackSuffixes.contains(two)) return true;
  }
  return _fallbackSuffixes.contains(labels.last);
}
