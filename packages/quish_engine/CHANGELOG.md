# Changelog

## 1.0.0

- Added `UPI` (`upi://pay?...`) hand-written parser with case-insensitive keys
  and duplicate parameter detection.
- Added all 8 UPI rules (`UPI-MALFORMED`, `UPI-DUPLICATE-PARAM`,
  `UPI-AMOUNT-PREFILLED`, `UPI-LURE-NOTE`, `UPI-BRAND-MISMATCH`,
  `UPI-UNKNOWN-HANDLE`, `UPI-PERSONAL-VPA`, `UPI-NON-INR`).
- Added payment deep-link and non-URL payload rules (`PAY-DEEPLINK`,
  `TXT-SMS-PREFILLED`, `TXT-TEL`, `TXT-WIFI-OPEN`, `TXT-EMAIL`, `TXT-PLAIN`)
  and `#Intent;...;end` `scheme=`/`package=` parsing.
- Added `URL-BRAND-OTHER-DOMAIN` and scheme-less short-IP / bracketed-IPv6
  classification.
- Extended golden corpus to 168+ synthetic cases across URL, UPI, and payload
  types, covering every non-list rule.
- Review fixes: empty intent blocks no longer throw; raw non-ASCII UPI values
  are kept; fractions and dates are text; `http(s)` intents stay URLs; SMS
  bodies may contain `?`; official brand names match in payee names;
  parameters hidden after `#` are flagged; brand tokens and lure words match
  as words.

## 0.1.0

- Initial pure-Dart engine with report model, scoring, IDNA/punycode subset,
  bundled PSL/brand/shortener/risky-TLD/confusable data, URL rules, user
  allow/deny lists, fuzz/benchmark suites, and `quish_engine:check` CLI.
