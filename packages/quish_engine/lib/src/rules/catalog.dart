import '../model/report.dart';

final class RuleMeta {
  const RuleMeta({
    required this.id,
    required this.severity,
    required this.weight,
    required this.suppressible,
    required this.title,
    required this.explanation,
  });

  final String id;
  final Severity severity;
  final int weight;
  final bool suppressible;
  final String title;
  final String explanation;

  Finding toFinding({String? evidence, String? explanation}) => Finding(
    ruleId: id,
    severity: severity,
    weight: weight,
    title: title,
    explanation: explanation ?? this.explanation,
    evidence: _clipEvidence(evidence),
    suppressible: suppressible,
  );
}

String? _clipEvidence(String? raw) {
  if (raw == null || raw.length <= 120) return raw;
  // Avoid splitting a UTF-16 surrogate pair at index 119.
  var end = 120;
  final last = raw.codeUnitAt(end - 1);
  if (last >= 0xD800 && last <= 0xDBFF) end--;
  return raw.substring(0, end);
}

const Map<String, RuleMeta> ruleCatalog = {
  'INPUT-TOO-LONG': RuleMeta(
    id: 'INPUT-TOO-LONG',
    severity: Severity.medium,
    weight: 25,
    suppressible: false,
    title: 'Input truncated at 4096 characters',
    explanation: 'This payload was longer than 4,096 characters, so extra trailing data was cut off before analysis.',
  ),
  'INPUT-BIDI-CONTROL': RuleMeta(
    id: 'INPUT-BIDI-CONTROL',
    severity: Severity.critical,
    weight: 70,
    suppressible: false,
    title: 'Hidden bidirectional or control characters',
    explanation: 'Contains invisible control or text-direction characters that can reverse or disguise what a link or name appears to say.',
  ),
  'URL-SCHEME-DANGEROUS': RuleMeta(
    id: 'URL-SCHEME-DANGEROUS',
    severity: Severity.critical,
    weight: 70,
    suppressible: false,
    title: 'Dangerous non-web URL scheme',
    explanation: 'Uses a scheme that runs code, reads local files, or triggers an Android app action instead of opening a web page.',
  ),
  'URL-SCHEME-HTTP': RuleMeta(
    id: 'URL-SCHEME-HTTP',
    severity: Severity.low,
    weight: 10,
    suppressible: true,
    title: 'Unencrypted HTTP link',
    explanation: 'Uses plain HTTP without HTTPS encryption, so anyone on the network can read or alter the connection.',
  ),
  'URL-HOST-IP': RuleMeta(
    id: 'URL-HOST-IP',
    severity: Severity.high,
    weight: 45,
    suppressible: false,
    title: 'Raw IP address instead of domain name',
    explanation: 'Points directly to a numeric IP address rather than a named website, which is unusual for legitimate services.',
  ),
  'URL-USERINFO': RuleMeta(
    id: 'URL-USERINFO',
    severity: Severity.critical,
    weight: 70,
    suppressible: false,
    title: 'Deceptive @ login prefix in URL',
    explanation: 'Includes an @ sign before the real host. Browsers ignore the text before @, so it is often used to fake a trusted brand.',
  ),
  'URL-NONSTD-PORT': RuleMeta(
    id: 'URL-NONSTD-PORT',
    severity: Severity.medium,
    weight: 25,
    suppressible: true,
    title: 'Unusual network port in URL',
    explanation: 'Connects to a port other than standard web ports 80 or 443, which is rare for legitimate public pages.',
  ),
  'URL-ENCODED-HOST': RuleMeta(
    id: 'URL-ENCODED-HOST',
    severity: Severity.high,
    weight: 45,
    suppressible: false,
    title: 'Percent-encoded characters in host',
    explanation: 'Uses % escapes inside the domain name to obscure where the link actually points.',
  ),
  'URL-IDN-PUNYCODE': RuleMeta(
    id: 'URL-IDN-PUNYCODE',
    severity: Severity.low,
    weight: 10,
    suppressible: true,
    title: 'Internationalised (punycode) domain',
    explanation: 'Uses xn-- encoding for non-ASCII characters. Legitimate sites use this too, but attackers also abuse look-alike characters.',
  ),
  'URL-IDN-MIXED-SCRIPT': RuleMeta(
    id: 'URL-IDN-MIXED-SCRIPT',
    severity: Severity.critical,
    weight: 70,
    suppressible: false,
    title: 'Mixed alphabets in domain label',
    explanation: 'Mixes Latin letters with Cyrillic, Greek, or Armenian characters in one label to mimic a trusted domain name.',
  ),
  'URL-CONFUSABLE-BRAND': RuleMeta(
    id: 'URL-CONFUSABLE-BRAND',
    severity: Severity.critical,
    weight: 70,
    suppressible: false,
    title: 'Look-alike characters impersonating a brand',
    explanation: 'Uses look-alike Unicode letters whose visual skeleton matches an official brand domain.',
  ),
  'URL-SHORTENER': RuleMeta(
    id: 'URL-SHORTENER',
    severity: Severity.medium,
    weight: 25,
    suppressible: true,
    title: 'Link shortener hides destination',
    explanation: 'Points to a URL shortening service, so you cannot tell the final website from the QR code alone.',
  ),
  'URL-TLD-RISKY': RuleMeta(
    id: 'URL-TLD-RISKY',
    severity: Severity.medium,
    weight: 25,
    suppressible: true,
    title: 'High-abuse top-level domain',
    explanation: 'Uses a domain ending frequently seen in phishing campaigns due to low registration barriers.',
  ),
  'URL-TYPOSQUAT': RuleMeta(
    id: 'URL-TYPOSQUAT',
    severity: Severity.high,
    weight: 45,
    suppressible: true,
    title: 'Domain closely misspells a known brand',
    explanation: 'The domain name differs by only one or two character edits from an official brand domain.',
  ),
  'URL-BRAND-IN-SUBDOMAIN': RuleMeta(
    id: 'URL-BRAND-IN-SUBDOMAIN',
    severity: Severity.high,
    weight: 45,
    suppressible: true,
    title: 'Brand name placed in subdomain',
    explanation: 'Puts a known brand name in the subdomain while the real registered domain belongs to someone else.',
  ),
  'URL-BRAND-IN-PATH': RuleMeta(
    id: 'URL-BRAND-IN-PATH',
    severity: Severity.medium,
    weight: 25,
    suppressible: true,
    title: 'Brand name in path on unrelated domain',
    explanation: 'Mentions a known brand in the page path or query, even though the domain is not one of that brand\'s official sites.',
  ),
  'URL-DEEP-SUBDOMAINS': RuleMeta(
    id: 'URL-DEEP-SUBDOMAINS',
    severity: Severity.low,
    weight: 10,
    suppressible: true,
    title: 'Excessively deep subdomains',
    explanation: 'Has four or more subdomain levels before the main domain, a common trick to push the real domain out of view.',
  ),
  'URL-LONG-HOST': RuleMeta(
    id: 'URL-LONG-HOST',
    severity: Severity.low,
    weight: 10,
    suppressible: true,
    title: 'Unusually long host name',
    explanation: 'The host name is longer than 60 characters, which can hide the true domain on small phone screens.',
  ),
  'URL-LURE-KEYWORDS': RuleMeta(
    id: 'URL-LURE-KEYWORDS',
    severity: Severity.medium,
    weight: 25,
    suppressible: true,
    title: 'Urgent or lure wording in link path',
    explanation: 'Contains words common in phishing links such as KYC, verify, refund, OTP, or login.',
  ),
  'URL-APK-DOWNLOAD': RuleMeta(
    id: 'URL-APK-DOWNLOAD',
    severity: Severity.critical,
    weight: 70,
    suppressible: false,
    title: 'Direct Android APK download link',
    explanation: 'Points directly to an Android installer (.apk) file. Installing apps from QR links bypasses store checks and often installs malware.',
  ),
  'URL-UNPARSABLE': RuleMeta(
    id: 'URL-UNPARSABLE',
    severity: Severity.medium,
    weight: 25,
    suppressible: false,
    title: 'Malformed or unparsable URL',
    explanation: 'Starts with a URL scheme, but the host or port could not be parsed cleanly. Browsers and apps may handle malformed URLs unpredictably.',
  ),
  'UPI-MALFORMED': RuleMeta(
    id: 'UPI-MALFORMED',
    severity: Severity.high,
    weight: 45,
    suppressible: false,
    title: 'Malformed UPI payment link',
    explanation: 'Missing a valid payee address (pa) or contains broken encoding, so its payment target cannot be trusted.',
  ),
  'UPI-DUPLICATE-PARAM': RuleMeta(
    id: 'UPI-DUPLICATE-PARAM',
    severity: Severity.high,
    weight: 45,
    suppressible: false,
    title: 'Repeated UPI parameter',
    explanation: 'Repeats the same UPI parameter key, which different payment apps may interpret differently.',
  ),
  'UPI-AMOUNT-PREFILLED': RuleMeta(
    id: 'UPI-AMOUNT-PREFILLED',
    severity: Severity.medium,
    weight: 25,
    suppressible: false,
    title: 'Pre-filled payment amount',
    explanation: 'UPI never needs you to scan a code or enter your PIN to receive money. A pre-filled amount means this code takes money from you.',
  ),
  'UPI-LURE-NOTE': RuleMeta(
    id: 'UPI-LURE-NOTE',
    severity: Severity.high,
    weight: 45,
    suppressible: false,
    title: 'Lure wording in UPI note or name',
    explanation: 'Uses words like refund, cashback, prize, or KYC in a payment request, a classic trick to get you to pay instead of receive.',
  ),
  'UPI-BRAND-MISMATCH': RuleMeta(
    id: 'UPI-BRAND-MISMATCH',
    severity: Severity.high,
    weight: 45,
    suppressible: true,
    title: 'Payee name claims brand not in VPA',
    explanation: 'The display name mentions a known brand, but the underlying UPI ID does not match that brand.',
  ),
  'UPI-UNKNOWN-HANDLE': RuleMeta(
    id: 'UPI-UNKNOWN-HANDLE',
    severity: Severity.medium,
    weight: 25,
    suppressible: true,
    title: 'Unrecognised UPI bank handle',
    explanation: 'The part after @ is not in the bundled list of known Indian payment provider handles.',
  ),
  'UPI-PERSONAL-VPA': RuleMeta(
    id: 'UPI-PERSONAL-VPA',
    severity: Severity.info,
    weight: 0,
    suppressible: true,
    title: 'Payee VPA looks like a personal number',
    explanation: 'The UPI ID starts with a 10-digit mobile number, which usually belongs to an individual rather than a business.',
  ),
  'UPI-NON-INR': RuleMeta(
    id: 'UPI-NON-INR',
    severity: Severity.medium,
    weight: 25,
    suppressible: false,
    title: 'Non-INR currency in UPI link',
    explanation: 'Specifies a currency other than INR, which is abnormal for domestic UPI QR payments.',
  ),
  'PAY-DEEPLINK': RuleMeta(
    id: 'PAY-DEEPLINK',
    severity: Severity.high,
    weight: 45,
    suppressible: false,
    title: 'Payment app deep link',
    explanation: 'Directly invokes a payment app or UPI collect flow. Never approve a payment or PIN prompt to receive money.',
  ),
  'TXT-SMS-PREFILLED': RuleMeta(
    id: 'TXT-SMS-PREFILLED',
    severity: Severity.medium,
    weight: 25,
    suppressible: true,
    title: 'Pre-filled SMS message',
    explanation: 'Opens an SMS draft with a pre-filled recipient and message, which can be abused for premium-rate SMS or social engineering.',
  ),
  'TXT-TEL': RuleMeta(
    id: 'TXT-TEL',
    severity: Severity.info,
    weight: 0,
    suppressible: true,
    title: 'Phone call link',
    explanation:
        'Contains a telephone number link. Verify the caller before dialling.',
  ),
  'TXT-WIFI-OPEN': RuleMeta(
    id: 'TXT-WIFI-OPEN',
    severity: Severity.info,
    weight: 0,
    suppressible: true,
    title: 'Open (unencrypted) Wi-Fi network',
    explanation: 'Configures an open Wi-Fi connection with no password encryption, exposing traffic on the network.',
  ),
  'TXT-EMAIL': RuleMeta(
    id: 'TXT-EMAIL',
    severity: Severity.info,
    weight: 0,
    suppressible: true,
    title: 'Email address link',
    explanation: 'Opens a mailto link. Verify the recipient before sending sensitive information.',
  ),
  'TXT-PLAIN': RuleMeta(
    id: 'TXT-PLAIN',
    severity: Severity.info,
    weight: 0,
    suppressible: true,
    title: 'Plain text',
    explanation: 'Input was classified as plain text.',
  ),
  'LIST-DENY': RuleMeta(
    id: 'LIST-DENY',
    severity: Severity.critical,
    weight: 70,
    suppressible: false,
    title: 'Matched your deny list',
    explanation:
        'You previously added this domain or UPI address to your deny list.',
  ),
  'LIST-ALLOW': RuleMeta(
    id: 'LIST-ALLOW',
    severity: Severity.info,
    weight: 0,
    suppressible: false,
    title: 'Matched your allow list',
    explanation: 'Matched your allow list, so suppressible warnings were hidden. Critical safety warnings remain active.',
  ),
};
