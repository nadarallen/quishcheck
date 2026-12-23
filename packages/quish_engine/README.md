# quish_engine

Pure-Dart, deterministic QR and link risk analysis engine for **quishcheck**.
Zero runtime dependencies and no network or filesystem I/O in `lib/`.

## Usage (CLI)

From `packages/quish_engine`:

```bash
dart run quish_engine:check "<text>"
dart run quish_engine:check --json "<text>"
```

Exit codes:

- `0` — `noFlags` (score 0–19)
- `1` — `caution` (score 20–49)
- `2` — `dangerous` (score ≥ 50 or any critical finding)
- `64` — usage error

## Rule catalogue

Score is `min(100, sum of finding weights)` with weights: `info=0`, `low=10`,
`medium=25`, `high=45`, `critical=70`. Any `critical` finding forces `dangerous`.

| Rule ID | Kind | Severity | Suppressible | Description |
|---|---|---|---|---|
| `INPUT-TOO-LONG` | any | medium | no | Input exceeds 4,096 UTF-16 code units and is truncated |
| `INPUT-BIDI-CONTROL` | any | critical | no | Hidden bidi override or control characters |
| `URL-SCHEME-DANGEROUS` | url | critical | no | `javascript:`, `data:`, `file:`, `vbscript:`, or non-payment `intent:` |
| `URL-SCHEME-HTTP` | url | low | yes | Plain unencrypted `http:` link |
| `URL-HOST-IP` | url | high | no | IPv4 (dotted, decimal, octal, hex, short) or bracketed IPv6 literal |
| `URL-USERINFO` | url | critical | no | Deceptive `@` userinfo prefix (including `\` and `%40` tricks) |
| `URL-NONSTD-PORT` | url | medium | yes | Explicit port other than `80` or `443` |
| `URL-ENCODED-HOST` | url | high | no | Percent-encoded characters inside the host |
| `URL-IDN-PUNYCODE` | url | low | yes | Punycode (`xn--`) label in the host |
| `URL-IDN-MIXED-SCRIPT` | url | critical | no | Label mixes Latin with Cyrillic, Greek, or Armenian |
| `URL-CONFUSABLE-BRAND` | url | critical | no | Confusable skeleton matches an official brand domain |
| `URL-SHORTENER` | url | medium | yes | Registrable domain matches a bundled URL shortener |
| `URL-TLD-RISKY` | url | medium | yes | Public suffix matches a high-abuse TLD list |
| `URL-TYPOSQUAT` | url | high | yes | Damerau–Levenshtein distance ≤ 2 (≤ 1 for length < 5) to a brand label |
| `URL-BRAND-OTHER-DOMAIN` | url | low | yes | First label equals a brand keyword on an unlisted domain ending |
| `URL-BRAND-IN-SUBDOMAIN` | url | high | yes | Brand keyword in a subdomain of an unrelated domain |
| `URL-BRAND-IN-PATH` | url | medium | yes | Brand keyword in the path or query of an unrelated domain |
| `URL-DEEP-SUBDOMAINS` | url | low | yes | Four or more labels left of the registrable domain |
| `URL-LONG-HOST` | url | low | yes | Host length exceeds 60 characters |
| `URL-LURE-KEYWORDS` | url | medium | yes | Lure or urgency wording in the path or query |
| `URL-APK-DOWNLOAD` | url | critical | no | Path or query points to an `.apk` installer |
| `URL-UNPARSABLE` | url | medium | no | Explicit-scheme URL fails host or port parsing |
| `UPI-MALFORMED` | upi | high | no | Missing `pa`, invalid VPA syntax, or invalid percent-encoding |
| `UPI-DUPLICATE-PARAM` | upi | high | no | Repeated query parameter key (case-insensitive) |
| `UPI-AMOUNT-PREFILLED` | upi | medium | no | Pre-filled `am` parameter (you never scan to receive money) |
| `UPI-LURE-NOTE` | upi | high | no | English or Hinglish lure wording in `tn` or `pn` |
| `UPI-BRAND-MISMATCH` | upi | high | yes | `pn` claims a brand whose token is absent from the VPA local part |
| `UPI-UNKNOWN-HANDLE` | upi | medium | yes | VPA `@handle` absent from the bundled list (not proof of fraud) |
| `UPI-PERSONAL-VPA` | upi | info | yes | VPA local part is a 10-digit mobile number |
| `UPI-NON-INR` | upi | medium | no | `cu` present and not `INR` |
| `PAY-DEEPLINK` | paymentDeepLink | high | no | `upi://collect`, `tez:`, `phonepe:`, `paytmmp:`, or payment `intent:` |
| `TXT-SMS-PREFILLED` | sms | medium | yes | `sms:` or `smsto:` link with a pre-filled message body |
| `TXT-TEL` | tel | info | yes | Telephone link (`tel:`) |
| `TXT-WIFI-OPEN` | wifi | info | yes | Open Wi-Fi configuration (`WIFI:` with `T:nopass`) |
| `TXT-EMAIL` | email | info | yes | Email link (`mailto:`) |
| `TXT-PLAIN` | text | info | yes | Plain text payload |
| `LIST-DENY` | any | critical | no | Matched user deny list |
| `LIST-ALLOW` | any | info | n/a | Matched user allow list (suppressible findings dropped) |

## Known limitations

- **IDNA / Unicode normalisation**: NFC and full UTS #46 mapping are not
  applied; pre-IDNA normalisation maps ideographic/full-width dots (`U+3002`,
  `U+FF0E`, `U+FF61`) and full-width ASCII (`U+FF01`–`U+FF5E`), and strips
  `U+00AD`, `U+200B`, and `U+FEFF`.
- **PSL scope**: Bundles the Public Suffix List ICANN section only (private
  domains such as `uk.com` or `github.io` are not split as public suffixes).
- **Heuristics and bundled lists**: Rules rely on static heuristics and curated
  lists without network lookups. Short brand labels can trigger typosquat
  cautions (`URL-TYPOSQUAT`), and `upi_handles.txt` is an incomplete,
  unverified list (a missing handle is not proof of fraud).
