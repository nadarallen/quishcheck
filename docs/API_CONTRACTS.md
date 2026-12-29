# Interface contracts: quishcheck

_Owner: architect. Contracts change first, in their own task, before any dependent work. Status: **Proposed** with ADRs 0001 and 0002._
Versioning:
- The engine's public API follows semver on `packages/quish_engine/pubspec.yaml`.
- The report JSON carries `"schema": 1`.
- The export file carries `"version": 1`.
- The platform channel names carry `/v1`.

Any breaking change bumps the matching number and adds a migration note here.

## 1. Engine API (`package:quish_engine/quish_engine.dart`)

### 1.1 Entry point
```dart
final class QuishEngine {
  const QuishEngine({UserLists lists = UserLists.empty});
  /// Never throws. Deterministic. Input is truncated to 4096 UTF-16 code units.
  CheckReport analyze(String input);
  /// Applies this engine's lists to an earlier report and keeps its findings about the raw input.
  CheckReport recheck(CheckReport report);
}
final class UserLists {            // values already normalised by the caller
  const UserLists({Set<String> allow = const {}, Set<String> deny = const {}});
  static const empty = UserLists();
}
const String engineVersion;        // e.g. '1.0.0'
const String rulesetVersion;       // e.g. '2026.12.0'
```

### 1.2 Report types
```dart
enum PayloadKind { url, upi, paymentDeepLink, sms, tel, email, wifi, text }
enum Severity { info, low, medium, high, critical }   // weights below
enum Verdict { noFlags, caution, dangerous }

final class Finding {
  final String ruleId;        // from §1.4, never free text
  final Severity severity;
  final int weight;           // 0..100
  final String title;         // ≤ 60 chars, English
  final String explanation;   // ≤ 280 chars, plain English, no jargon without a gloss
  final String? evidence;     // offending substring, ≤ 120 chars, never the whole input
  final bool suppressible;    // may an allow-list match drop it?
}

final class CheckReport {
  final int schema;           // 1
  final String input;         // sanitised, ≤ 4096
  final PayloadKind kind;
  final String? displayTarget;      // Unicode host (url) | lower-cased VPA (upi) | null
  final String? registrableDomain;  // ASCII (punycode) eTLD+1, url only
  final UpiPayment? upi;            // upi only
  final List<Finding> findings;     // sorted: severity desc, then ruleId asc
  final int score;            // 0..100 = min(100, Σ weight)
  final Verdict verdict;      // dangerous if score ≥ 50 or any critical; caution if 20..49; else noFlags
  final String engineVersion;
  final String rulesetVersion;
  Map<String, Object?> toJson();
  factory CheckReport.fromJson(Map<String, Object?> json); // round-trips exactly
}

final class UpiPayment {
  final String? payeeVpa, payeeName, amount, currency, note, merchantCode, txnRef, mode;
  final String? handle;            // part after '@', lower-case
  final List<String> duplicateKeys;
}
```
Severity weights: `info 0`, `low 10`, `medium 25`, `high 45`, `critical 70`.

### 1.3 Normalisation helpers (exported, used by the lists UI)
- `String? normalizeListValue(String raw)`:
  - A URL or host becomes the ASCII registrable domain, lower-cased.
  - Text that looks like a VPA becomes the lower-cased VPA.
  - Anything else returns `null`, and the UI rejects it.
- `bool isValidVpa(String s)`: `^[a-zA-Z0-9._-]{2,256}@[a-zA-Z][a-zA-Z0-9.-]{1,63}$`.

### 1.4 Rule catalogue (IDs are stable; weights are part of `rulesetVersion`)

| Rule ID | Kind | Severity | Suppressible | Fires when |
|---|---|---|---|---|
| INPUT-TOO-LONG | any | medium | no | input > 4096 |
| INPUT-BIDI-CONTROL | any | critical | no | U+202A–202E, U+2066–2069, U+200E/F, or C0/C1 controls other than \t\n\r |
| URL-SCHEME-DANGEROUS | url | critical | no | `javascript:`, `data:`, `file:`, `vbscript:`, `intent:` (non-payment) |
| URL-SCHEME-HTTP | url | low | yes | `http:` |
| URL-HOST-IP | url | high | no | IPv4 (dotted, decimal, octal, hex) or IPv6 literal host |
| URL-USERINFO | url | critical | no | userinfo present (`a@b`), including backslash and `%40` tricks |
| URL-NONSTD-PORT | url | medium | yes | port present and not 80 or 443 |
| URL-ENCODED-HOST | url | high | no | `%` in the raw host |
| URL-IDN-PUNYCODE | url | low | yes | any `xn--` label |
| URL-IDN-MIXED-SCRIPT | url | critical | no | one label mixes Latin with Cyrillic, Greek or Armenian |
| URL-CONFUSABLE-BRAND | url | critical | no | confusable skeleton of the registrable domain = a brand's official domain, and the domain is not official |
| URL-SHORTENER | url | medium | yes | registrable domain in the shorteners list |
| URL-TLD-RISKY | url | medium | yes | public suffix in the risky-TLD list |
| URL-TYPOSQUAT | url | high | yes | EN-5 distance rule against brand domains |
| URL-BRAND-IN-SUBDOMAIN | url | high | yes | brand keyword in a label left of the registrable domain, and the domain is not official |
| URL-BRAND-IN-PATH | url | medium | yes | brand keyword in the path or query, and the domain is not official |
| URL-BRAND-OTHER-DOMAIN | url | low | yes | the registrable domain's first label exactly equals a brand keyword, but the domain is not one of that brand's official domains |
| URL-DEEP-SUBDOMAINS | url | low | yes | ≥ 4 labels left of the registrable domain |
| URL-LONG-HOST | url | low | yes | host length > 60 |
| URL-LURE-KEYWORDS | url | medium | yes | ≥ 1 lure keyword (`kyc`, `verify`, `refund`, `reward`, `otp`, `login`, `update`, `blocked`, …) in the path or query |
| URL-APK-DOWNLOAD | url | critical | no | path ends with `.apk`, or the query names an `.apk` file |
| URL-UNPARSABLE | url | medium | no | explicit-scheme URL cannot be parsed into a valid host or port |
| UPI-MALFORMED | upi | high | no | no `pa`, invalid VPA, unparsable query |
| UPI-DUPLICATE-PARAM | upi | high | no | any key repeated |
| UPI-AMOUNT-PREFILLED | upi | medium | no | `am` present (explains "you never scan or enter a PIN to receive money") |
| UPI-LURE-NOTE | upi | high | no | `tn` or `pn` contains a lure keyword (en + common Hinglish: `refund`, `cashback`, `prize`, `lottery`, `kyc`, `reward`, `paisa milega`, …) |
| UPI-BRAND-MISMATCH | upi | high | yes | `pn` contains a brand keyword, and the VPA's local part does not contain that brand's token |
| UPI-UNKNOWN-HANDLE | upi | medium | yes | handle not in the bundled PSP handle list |
| UPI-PERSONAL-VPA | upi | info | yes | VPA local part is a 10-digit mobile number (context for the mismatch rule) |
| UPI-NON-INR | upi | medium | no | `cu` present and not `INR` |
| PAY-DEEPLINK | paymentDeepLink | high | no | `upi://collect`, `tez:`, `phonepe:`, `paytmmp:`, `intent://…` with a UPI or payment-app scheme or package; an intent with `scheme=http`/`https`, or with no `#Intent;…;end` block, is never a payment deep link |
| TXT-SMS-PREFILLED | sms | medium | yes | `sms:`/`smsto:` with a body |
| TXT-TEL | tel | info | yes | `tel:` |
| TXT-WIFI-OPEN | wifi | info | yes | `WIFI:` with `T:nopass` |
| TXT-EMAIL | email | info | yes | `mailto:` |
| TXT-PLAIN | text | info | yes | no other kind matched |
| LIST-DENY | any | critical | no | registrable domain or VPA on the deny list |
| LIST-ALLOW | any | info | n/a | on the allow list; the suppressible findings are dropped |

Bundled data files are in `packages/quish_engine/data/`. Each has a header with its source URL, access date and licence, and the same is recorded in `data/SOURCES.md` and `THIRD_PARTY_NOTICES.md`.
- `public_suffix_list.dat`: ICANN section, MPL-2.0
- `brands.json`: hand-curated, ≥ 60 brands, with Indian banks, UPI apps, government, e-commerce and couriers
- `shorteners.txt`
- `risky_tlds.txt`
- `upi_handles.txt`
- `confusables_subset.txt`: Unicode License v3
- `lure_keywords.json`

`brands.json` entry:
```json
{"id": "sbi", "names": ["sbi", "state bank"], "keywords": ["sbi", "onlinesbi", "yonosbi"],
 "officialDomains": ["onlinesbi.sbi", "sbi.co.in", "sbi.bank.in"], "upiTokens": ["sbi"]}
```

### 1.5 CLI
`dart run quish_engine:check [--json] <text>`. Exit codes: `0` noFlags, `1` caution, `2` dangerous, `64` usage error.

## 2. Platform channel: share intake (Android → Dart)

- MethodChannel `quishcheck/share/v1`:
  - `getInitialShare` → `null | Map` (below). It consumes the share, so a second call returns `null`.
  - `discardFile(path: String)` → `bool`. Deletes a cached image. Refused unless the path is under the share-cache directory.
- EventChannel `quishcheck/share/events/v1` emits the same Map for each `onNewIntent`.

Payload map:

| key | type | when |
|---|---|---|
| `kind` | `"text"` \| `"image"` \| `"error"` | always |
| `text` | String ≤ 4096 (truncated by Kotlin, `truncated: true` set) | kind=text; from `EXTRA_TEXT` (falling back to `EXTRA_SUBJECT`) |
| `truncated` | bool | kind=text |
| `path` | absolute path under `cacheDir/share/` | kind=image |
| `mime` | String | kind=image |
| `error` | `"too_large"` (> 10 MB) \| `"unreadable"` \| `"unsupported_mime"` | kind=error |

Rules:
- Kotlin never logs extras.
- `ACTION_SEND_MULTIPLE` is not supported (no intent filter).
- Stale share-cache files older than 1 h are deleted on app start.

## 3. Redirect expansion (Dart, `lib/features/expand/` + `lib/net/`)

### 3.1 API
```dart
abstract interface class HttpTransport {            // lib/net/
  Future<HopResponse> head(Uri url, InternetAddress pinned, {required Duration timeout});
  Future<HopResponse> getFirstByte(Uri url, InternetAddress pinned, {required Duration timeout});
}
abstract interface class AddressResolver { Future<List<InternetAddress>> lookup(String host); }

final class ExpansionService {
  /// Throws ExpansionDisabled if settings.expansionEnabled is false or token is invalid/used.
  Future<ExpansionResult> expand(Uri start, ConsentToken token, {CancelToken? cancel});
}
final class ExpansionResult {
  final List<Hop> hops;            // includes the start URL as hop 0
  final Uri? finalUrl;             // last http(s) URL reached
  final String? terminalNonHttp;   // e.g. 'upi://pay?...' (shown, never followed)
  final StopReason stop;
  final CheckReport? finalReport;  // engine report for finalUrl / terminalNonHttp
  Map<String, Object?> toJson();   // stored in checks.expansion_json
}
final class Hop { final Uri url; final int? status; final String? address; final int elapsedMs; final CheckReport report; }
enum StopReason { completed, maxHops, blockedAddress, blockedPort, blockedScheme, dnsError,
                  tlsError, timeout, httpError, cancelled, nonHttpLocation }
```

### 3.2 Limits
- Up to 5 redirects (6 requests in all).
- Connect timeout 4 s, 5 s per hop, 15 s in total.
- Ports 80 and 443 only.
- Headers sent are `User-Agent: quishcheck/<version>`, `Accept: */*` and `Accept-Encoding: identity`. There is no cookie jar and no auth. Redirect status codes are 301, 302, 303, 307 and 308. Any other status ends the chain as `completed`.

### 3.3 Blocked address ranges (refused if **any** resolved address matches)
- **IPv4:**
  - `0.0.0.0/8`, `10.0.0.0/8`, `100.64.0.0/10`, `127.0.0.0/8`
  - `169.254.0.0/16`, which includes `169.254.169.254`
  - `172.16.0.0/12`, `192.0.0.0/24`, `192.0.2.0/24`, `192.88.99.0/24`, `192.168.0.0/16`
  - `198.18.0.0/15`, `198.51.100.0/24`, `203.0.113.0/24`
  - `224.0.0.0/4`, `240.0.0.0/4`, `255.255.255.255/32`
- **IPv6:**
  - `::/128`, `::1/128`, `100::/64`, `2001::/32` (Teredo), `2001:db8::/32`
  - `fc00::/7`, `fe80::/10`, `fec0::/10`, `ff00::/8`
  - `::ffff:0:0/96`, `64:ff9b::/96` and `2002::/16`: unwrap the embedded IPv4 and check it against the IPv4 list.

### 3.4 Consent
`ConsentToken` is minted only by `ConfirmExpandDialog`. It is single-use and expires after 60 s, and it is bound to the start URL.

## 4. Persistence and export

- Drift schema v1: see ARCHITECTURE §5 (the tables `checks`, `list_entries` and `settings`).
- Export (AP-7): the file is `quishcheck-history-<yyyyMMdd-HHmm>.json`.

```json
{"format": "quishcheck-history", "version": 1, "exportedAt": "2026-12-16T10:00:00Z",
 "engineVersion": "1.0.0", "rulesetVersion": "2026.12.0",
 "entries": [{"createdAt": "…Z", "source": "scan|paste|share_text|share_image",
              "report": { /* CheckReport.toJson() */ }, "expansion": null}]}
```
Times are UTC ISO-8601 with no local time zone. Import is not supported in v1.

## 5. Errors (user-facing)
Every failure maps to one fixed message ID in `lib/l10n/messages.dart` (English only). Raw exception text is never shown.

| ID | Shown when |
|---|---|
| `E_CAMERA_DENIED` | camera permission is denied |
| `E_NO_QR` | an image contains no QR code |
| `E_SHARE_TOO_LARGE` | a shared image is over 10 MB |
| `E_SHARE_UNREADABLE` | a shared file can't be read |
| `E_DB` | a database operation fails |
| `E_EXPAND_DISABLED` | expansion is turned off in settings |
| `E_EXPAND_<STOPREASON>` | an expansion stops early (one ID per `StopReason`) |
