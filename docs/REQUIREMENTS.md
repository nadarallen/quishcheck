# Requirements: quishcheck

_Owner: coordinator. IDs are stable. Never drop or renumber a requirement during compaction. Change one only with the user's approval, and log the change below._
Priority: **M** = must (v1), **S** = should (v1 if time allows, cut before M items slip), **C** = could (post-v1).

## Functional: input

| ID | Requirement | Priority | Source |
|---|---|---|---|
| IN-1 | Scan a QR code with the rear camera, and analyse the first decoded payload. | M | research §3.2 |
| IN-2 | Paste or type text into a check field and analyse it. | M | research §3.2 |
| IN-3 | Act as an Android share-sheet target for `text/plain` ("Share → quishcheck"). The shared text is analysed straight away, with nothing opened. | M | brief |
| IN-4 | Act as a share target for `image/*`: decode the QR code in a shared screenshot (for example a UPI QR forwarded on WhatsApp) and analyse it. | S | architect (fits the India UPI scam flow) |
| IN-5 | If an image or frame has several QR codes, list them and let the user pick one. | C | architect |
| IN-6 | Input is capped at 4,096 characters. Longer input is truncated and flagged (`INPUT-TOO-LONG`). | M | architect |

## Functional: analysis engine

| ID | Requirement | Priority | Source |
|---|---|---|---|
| EN-1 | Classify each payload as `url`, `upi`, `sms`, `tel`, `email`, `wifi`, `paymentDeepLink` or `text`. | M | architect |
| EN-2 | URL rules: dangerous schemes (`javascript:`, `data:`, `file:`, `intent:`), plain `http`, an IP-literal host (including decimal, octal and hex IPv4), userinfo (`brand.com@evil`), a non-standard port, and a percent-encoded host. | M | research, critique |
| EN-3 | IDN rules: decode punycode (RFC 3492). Flag `xn--` labels, mixed-script labels, and confusable skeletons that match a bundled brand domain. | M | research |
| EN-4 | Flag known URL shorteners and risky TLDs from bundled lists. Each list records its source and the date it was accessed. | M | research |
| EN-5 | Typosquat rule: the registrable label (found using the Public Suffix List) is within Damerau–Levenshtein distance ≤ 2 of a bundled brand domain, and is not an exact match. Labels shorter than 5 characters use distance ≤ 1. | M | research |
| EN-6 | Brand impersonation: a brand keyword in the subdomain or path while the registrable domain is not one of that brand's official domains. | M | architect |
| EN-7 | Structure rules: deep subdomains (≥ 4 labels below the registrable domain), host length > 60, lure keywords in the path or query, and a direct `.apk` download (high severity). | M | architect (APK scams are common in India) |
| EN-8 | Bidi or control characters anywhere in the input (for example U+202E) produce a critical finding. | M | architect |
| EN-9 | UPI rules for `upi://pay`: malformed or missing `pa`, a duplicate `pa`, invalid VPA syntax, a pre-filled `am` ("you never scan to receive money"), lure words in `tn`, a brand name in `pn` with a personal VPA, an unknown PSP handle, and `cu` other than INR. | M | critique alt. 3 |
| EN-10 | Flag non-standard payment schemes (`upi://collect`, `tez://`, `phonepe://`, `paytmmp://`, `intent://…upi`) as `paymentDeepLink` with an explanation. | M | critique alt. 3 |
| EN-11 | Other payloads: `sms:` with a pre-filled body (medium), `tel:` (info), `WIFI:` open network (info), `mailto:` (info), plain text (info). | S | architect |
| EN-12 | Every finding carries a rule ID, severity, weight, a one-line title, a plain-English explanation and the offending evidence substring. | M | brief ("explainable") |
| EN-13 | Score = min(100, Σ weights). Verdict: `noFlags` (0–19), `caution` (20–49), `dangerous` (≥ 50, or any critical finding). The UI never says "safe". | M | architect |
| EN-14 | User allow and deny lists, matched on the exact registrable domain or the lower-cased VPA. A deny match is critical. An allow match suppresses only findings marked `suppressible`. Hard rules (userinfo, bidi, dangerous scheme, APK, IDN mixed-script) are never suppressed. | M | research §3.2 |
| EN-15 | The engine is deterministic and never throws for any `String` input. It is pure Dart, with no Flutter, `dart:io` or network imports. | M | architect |
| EN-16 | A CLI, `dart run quish_engine:check "<text>"`, prints the report as text or as `--json`. | S | architect (demo and interview aid) |

## Functional: app

| ID | Requirement | Priority | Source |
|---|---|---|---|
| AP-1 | A verdict screen shows the verdict, the score, the host or VPA with its registrable part highlighted, and an expandable list of findings sorted by severity. | M | brief |
| AP-2 | quishcheck **never opens a link or launches a payment app by itself.** "Open in browser" is available only for `http(s)` URLs, after a confirmation dialog that shows the full host. For a `dangerous` verdict the user must also tick "I understand the risk". UPI and payment deep links are copy-only. | M | brief |
| AP-3 | A copy-to-clipboard action is always available. | M | architect |
| AP-4 | History in Drift: list, search (by host, VPA or text), view details, delete one entry, delete all. It can be paused in settings. | M | brief, research |
| AP-5 | History retention: entries older than N days are deleted on app start. The default is 90 days, and 0 means keep forever. | S | architect |
| AP-6 | Manage the allow and deny lists, and add a host or VPA to either list from the verdict screen. | M | research |
| AP-7 | Export history as JSON through the Android share sheet. The user first sees a warning that the export contains raw inputs. | S | research |
| AP-8 | A privacy screen states what is stored, where it is stored, that nothing is sent by default, and what turning on expansion changes. | M | research, critique |
| AP-9 | A camera-permission rationale screen before the first scan. Denial is handled (paste and share keep working). | M | critique |
| AP-10 | Material 3 light and dark themes. TalkBack labels on all actions. Text scales to 200 % without clipping on the verdict screen. | M | research (a11y) |

## Functional: opt-in redirect expansion

| ID | Requirement | Priority | Source |
|---|---|---|---|
| EX-1 | Expansion is **off by default** and turned on in settings. Even when it is on, it runs only when the user taps "Expand redirects" on a URL verdict and confirms a dialog explaining that the link's server (and possibly the sender) will see the request. | M | brief |
| EX-2 | Only `http` and `https`, only ports 80 and 443, at most 5 hops, a 4 s connect timeout, 5 s per hop and 15 s in total. The request is `HEAD`, falling back to `GET` with `Range: bytes=0-0` when `HEAD` gets 405 or 501. The body is never read. There are no cookies, no `Referer` and no credentials. | M | brief, ADR 0002 |
| EX-3 | SSRF guard: every hop's host is resolved, and the hop is refused if **any** resolved address is in a blocked range (private, loopback, link-local, CGNAT, multicast, reserved, documentation, metadata `169.254.169.254`, IPv6 ULA and link-local, plus IPv4-mapped, NAT64 and 6to4 forms of any of these). The connection goes to the vetted IP. | M | brief, critique §4 |
| EX-4 | A `Location` that is not http(s) (`intent:`, `upi:`, `market:` …) stops the chain and is shown, never followed. | M | architect |
| EX-5 | Every hop URL and the final URL are analysed by the engine, and the result shows the chain with a status per hop and a stop reason. | M | architect |
| EX-6 | The expansion result is stored with the history entry (only if history is on). | S | architect |

## Non-functional

| ID | Requirement | Target | Source |
|---|---|---|---|
| NF-1 | Offline by default: no network I/O unless EX-1 consent was given. This is enforced by a test and an import-boundary check. | 0 network calls in the default flow | critique §4 |
| NF-2 | Engine speed. | `analyze()` p95 < 20 ms for 4 KB input on the CI runner (JIT). Benchmark test with a generous budget. | architect |
| NF-3 | Engine test coverage. | ≥ 90 % lines, enforced in CI | architect |
| NF-4 | App test coverage (excluding generated `*.g.dart`). | ≥ 60 % lines, reported in CI and gated at 60 % | architect |
| NF-5 | Golden corpus. | ≥ 150 labelled synthetic cases. Every rule ID is hit by ≥ 2 positive and ≥ 1 negative case. | architect |
| NF-6 | Fuzz robustness. | 20,000 seeded random and mutated inputs: no throw, deterministic output | architect |
| NF-7 | APK size. | Release universal APK ≤ 40 MB (ML Kit is bundled) | architect, UNVERIFIED until M4 |
| NF-8 | Platform. | Android minSdk = Flutter 3.47 default (verify at M0). Target SDK = Flutter default. | brief |
| NF-9 | Toolchain is pinned. | Flutter 3.47.4 / Dart 3.13.3, in CI and in `.tool-versions` or the README | brief |
| NF-10 | No telemetry, no analytics SDK, no crash reporter. | Dependency allowlist in `AGENTS.md` | critique |

## Security and privacy

| ID | Requirement | Priority | Source |
|---|---|---|---|
| SEC-1 | No secrets in the repo. The release keystore and its passwords live only in GitHub Actions secrets, and `key.properties`, `*.jks` and `*.keystore` are gitignored. | M | critique §4 |
| SEC-2 | `android:allowBackup="false"` and data-extraction rules exclude the DB, so history never goes to cloud backup. | M | architect |
| SEC-3 | Never log raw inputs, URLs or VPAs. `print` and `debugPrint` are banned in `lib/` (CI grep). Errors carry rule IDs only. | M | critique §4 |
| SEC-4 | The only permissions are `CAMERA` and `INTERNET` (the latter is needed only for EX). No storage permissions. Shared images are copied to the app cache, capped at 10 MB, and deleted after decoding. | M | architect |
| SEC-5 | Only MainActivity is exported, and its intent filters are `MAIN/LAUNCHER` and `SEND` `text/plain` and `image/*`. No `VIEW` filters for http, so quishcheck never becomes a browser choice. | M | architect |
| SEC-6 | GitHub Actions are pinned by commit SHA. Workflow `permissions` default to `contents: read`, and only the release job gets `contents: write`. | M | architect |
| SEC-7 | Every release publishes a SHA-256 checksum. The README warns that a sideloaded APK triggers Play Protect, and explains how to verify the checksum and the signing certificate. | M | critique §4 |
| SEC-8 | No live malicious URLs in the repo. The corpus uses synthetic hosts, and the reserved `.example`/`.test`/`.invalid` names where a real TLD isn't needed. | M | architect |
| SEC-9 | `docs/THREAT_MODEL.md` (STRIDE-lite) covers the engine, the share channel, expansion, and local storage. | M | architect |

## Deliverables and process

| ID | Requirement | Priority | Source |
|---|---|---|---|
| DL-1 | CI on push and PR: `flutter analyze --fatal-infos`, `dart format` check, engine tests with coverage gate, app tests with coverage gate, `flutter build apk --release`. | M | brief |
| DL-2 | A release workflow on tag `v*`: a signed APK, a `.sha256` file, and a GitHub Release with notes. | M | brief |
| DL-3 | A README with a pitch, a GIF and ≥ 4 screenshots, a download link, how-to-verify steps, a privacy statement, a rule table, prior art, and how to build. | M | brief |
| DL-4 | A LICENSE (default MIT, see D1) and `THIRD_PARTY_NOTICES.md` for the bundled data (PSL under MPL-2.0, Unicode confusables under the Unicode License, plus list sources). | M | critique §4 |
| DL-5 | `docs/LEARNING.md`: an interview-readiness guide, a walk-through of every module, and 25+ likely questions with answers. The user hand-writes one rule (task M6-04). | M | critique §4 (learning goal) |

## Deviations from the critique (recorded so nobody "fixes" them back)
- The critique suggested dropping Drift (in favour of sqflite) and dropping redirect expansion from v1. The coordinator brief of 2026-12-16 keeps **Drift** and **opt-in, SSRF-aware expansion**, both of which the user approved. Expansion stays strictly opt-in (EX-1) and is the last feature milestone (M5), so it can be cut without touching the rest.
- Hindi l10n and the self-hosted API stay cut, as the critique said.

## Open questions
See `docs/plans/IMPLEMENTATION_PLAN.md` → "Open decisions" (D1–D5).

## Change log
- 2026-12-16: Project created.
- 2026-12-16: Requirements written by the architect from the research, the critique and the coordinator brief.
