# Preflight research: M1-04 to M1-10

- **Slug:** m1-remainder-preflight · **Date:** 2026-12-23 · **Author role:** researcher
- **Decision it feeds:** the Antigravity brief for M1-04..M1-10 (no ADR yet). Repo state checked: `b58650f`.

## Summary
- M1 can start. No M1 package has a known advisory, and all pinned CI actions are the latest releases.
- **Move Flutter 3.47.4 → 3.47.9 (Dart 3.13.7).** 3.47.4 is affected by a high-severity TLS advisory. It does not touch the offline engine, but it affects any Android build using `dart:io` TLS (M5, release). Wait on 3.50.x.
- **Biggest M1 correctness risk:** Dart's `Uri` does not parse hosts the way browsers do. `ParsedUrl` must take the host from the raw string.
- **Plan traps:** `test_psl.txt` contains private-section cases that an ICANN-only list must fail, and Indian bank domains have moved to `.bank.in`.
- **Needs a decision:** the EN-5 distance-2 typosquat rule flags many legitimate 5-letter names.
- Confidence: high on versions, advisories and parsing (checked directly); medium on brand domains; low on UPI handles (NPCI refused automated access).

All sources were accessed 2026-12-23. "Tested" means run on this host with Dart 3.13.3 in a scratch folder outside the repo.

## 1. Toolchain

| Item | In repo | Current | Source and date |
|---|---|---|---|
| Flutter / Dart | 3.47.4 / 3.13.3 | 3.50.4 / 3.14.4 stable (2026-12-21); last 3.47 patch is 3.47.9 / 3.13.7 (2026-10-29) | [release feed](https://storage.googleapis.com/flutter_infra_release/releases/releases_linux.json) |
| Gradle / AGP / Kotlin template | 9.3.1 / 9.1.0 / 2.4.0 | Same in 3.47.9; 9.5.0 / 9.3.1 / 2.4.20 in 3.50.4 | [3.47.9](https://github.com/flutter/flutter/blob/3.47.9/packages/flutter_tools/lib/src/android/gradle_utils.dart), [3.50.4](https://github.com/flutter/flutter/blob/3.50.4/packages/flutter_tools/lib/src/android/gradle_utils.dart) |
| `test_api` pinned by Flutter | 0.7.12 | 0.7.12 in 3.47.9; 0.7.14 in 3.50.4 | [3.47.9](https://github.com/flutter/flutter/blob/3.47.9/packages/flutter_test/pubspec.yaml), [3.50.4](https://github.com/flutter/flutter/blob/3.50.4/packages/flutter_test/pubspec.yaml) |

**Advisory: [GHSA-frr6-h895-5pxp](https://github.com/dart-lang/sdk/security/advisories/GHSA-frr6-h895-5pxp), high, 2026-10-23.**
- Eight eMudhra intermediate CA certificates were compromised, so TLS certificates can be forged.
- It affects `dart:io` TLS on Android and Windows, and on Linux where the CA bundle is not updated. Fixed in Flutter 3.47.8 and Dart 3.13.7. Apps must be rebuilt.
- Inference: `quish_engine` is not exposed, because it has no network code. M5 and the release APK are.

**Why 3.47.9 rather than 3.50.4 now**
- 3.47.9 also fixes a `flutter test` crash in pub workspaces, which this repo uses ([changelog](https://github.com/flutter/flutter/blob/3.47.9/CHANGELOG.md), 2026-10-29).
- Its `test_api` pin, SDK levels and Gradle template match 3.47.4, so little should change.
- 3.50 changes the Android toolchain defaults, and 3.50.1 had to fix Android configuration and missing-asset bugs ([changelog](https://github.com/flutter/flutter/blob/stable/CHANGELOG.md), 3.50.1 released 2026-11-20). Review it as its own task before M3 or M4.

Older advisory [GHSA-m9pm-2598-57rj](https://github.com/dart-lang/sdk/security/advisories/GHSA-m9pm-2598-57rj) (2022-09-28), on backslashes in Dart URLs, was fixed in 2.18.2. It shows this parsing area is security-relevant.

## 2. Packages

Versions and advisory lists come from the pub.dev API (`https://pub.dev/api/packages/<name>` and `/advisories`). No package below has a listed advisory or is discontinued.

| Package | Repo | Latest (published) | Note |
|---|---|---|---|
| [test](https://pub.dev/packages/test/changelog) | lock 1.31.1 | 1.34.0 (2026-12-08) | Needs `test_api` 0.7.16, so Flutter's pin blocks it. Keep 1.31.1. |
| [coverage](https://pub.dev/packages/coverage/changelog) | lock 1.16.2 | 1.16.2 (2026-11-24) | Current |
| [lints](https://pub.dev/packages/lints) | lock 6.1.0 | 6.1.0 (2026-01-30) | Current |
| [flutter_lints](https://pub.dev/packages/flutter_lints) | 6.0.0 | 6.0.0 (2025-05-27) | Current |
| [mobile_scanner](https://pub.dev/packages/mobile_scanner/changelog) | allowlist ^7.5.1 | 7.5.1 (2026-12-11) | See section 6 |
| [flutter_riverpod](https://pub.dev/packages/flutter_riverpod) | ^3.5.0 | 3.5.0 (2026-11-06) | M3 |
| [go_router](https://pub.dev/packages/go_router) | ^18.2.1 | 18.2.1 (2026-12-14) | M3 |
| [drift](https://pub.dev/packages/drift), [drift_dev](https://pub.dev/packages/drift_dev) | ^2.36.0 | 2.36.0 (2026-12-09) | M3 |
| [drift_flutter](https://pub.dev/packages/drift_flutter) | ^0.3.1 | 0.3.1 (2026-07-11) | M3 |
| [path_provider](https://pub.dev/packages/path_provider) | ^2.1.6 | 2.1.7 (2026-12-17) | Allowed by the range |
| [build_runner](https://pub.dev/packages/build_runner) | ^2.17.1 | 2.17.2 (2026-12-16) | Allowed by the range |
| [url_launcher](https://pub.dev/packages/url_launcher) | ^6.3.3 | 6.3.3 (2026-10-02) | M3 |
| [share_plus](https://pub.dev/packages/share_plus) | ^13.3.1 | 13.3.1 (2026-10-01) | M3 |
| [mocktail](https://pub.dev/packages/mocktail) | ^1.0.5 | 1.0.5 (2026-04-10) | M3 |

**Alternatives to our own code: ignore.** [punycode](https://pub.dev/packages/punycode) 1.0.0 (2021-02-25) and [public_suffix](https://pub.dev/packages/public_suffix) 3.0.0 (2021-04-01) both declare an SDK below 3.0.0. [punycoder](https://pub.dev/packages/punycoder) 0.3.0 (2026-02-26) is maintained, but the engine allows no runtime dependencies.

## 3. CI

| Action | Pinned | Latest release |
|---|---|---|
| [actions/checkout](https://github.com/actions/checkout/releases) | v7.0.1 | v7.0.1 (2026-07-20) |
| [actions/setup-java](https://github.com/actions/setup-java/releases) | v6.3.0 | v6.3.0 (2026-11-14) |
| [subosito/flutter-action](https://github.com/subosito/flutter-action/releases) | v2.24.0 | v2.24.0 (2026-12-13) |
| [actions/upload-artifact](https://github.com/actions/upload-artifact/releases) | v7.0.2 | v7.0.2 (2026-10-07) |

- Each pinned SHA matches its tag (checked through the GitHub API). None of the four repositories lists a published advisory.
- `ubuntu-latest` moved to Ubuntu 26.04 between 2026-10-19 and 2026-11-19 ([runner-images #14748](https://github.com/actions/runner-images/issues/14748), 2026-09-17). The repo's CI is [green at `b58650f`](https://github.com/nadarallen/quishcheck/actions/runs/50135564160) (2026-12-17). Pinning `ubuntu-26.04` would avoid the next silent move.
- NDK 28 was due to leave the runner images from 2026-10-01 ([#14745](https://github.com/actions/runner-images/issues/14745), 2026-09-17), and the current [26.04 image](https://github.com/actions/runner-images/blob/main/images/ubuntu/Ubuntu2604-Readme.md) (20261214) lists only 27, 29 and 30. Flutter 3.47 and 3.50 both default to [28.2.13676358](https://github.com/flutter/flutter/blob/3.47.9/packages/flutter_tools/gradle/src/main/kotlin/FlutterExtension.kt). Inference: if a later plugin needs the NDK, Gradle must download it, which adds time and a possible failure.

## 4. M1-04: bundled data

### Public Suffix List
- Current list: version `2026-12-22_15-21-24_UTC`, commit `fe28800c4579a7f3e65de62170b99e847a0c4f8e`. The file asks users to fetch it only from [publicsuffix.org](https://publicsuffix.org/list/public_suffix_list.dat).
- The ICANN section has 6,953 rules (about 205 KB), 446 of them non-ASCII. Convert those to ASCII in the generator, because `registrableDomain` takes an ASCII host.
- It contains `bank.in`, `co.in`, `gov.in`, `sbi`, `*.kawasaki.jp` and `!city.kawasaki.jp`.
- **Trap 1:** the official [test_psl.txt](https://github.com/publicsuffix/list/blob/main/tests/test_psl.txt) includes four `uk.com` cases. `uk.com` is a private-section rule, so with ICANN rules `b.example.uk.com` gives `uk.com`. Leave those cases out and say why; do not add the rule.
- **Trap 2:** that file has no `kawasaki.jp` or `co.in` cases. The plan's examples must be written by hand and not attributed to the file. It does cover the same logic with `kobe.jp` and `ck`.
- **Trap 3:** the file expects an unlisted TLD to use the default `*` rule (`b.example.example` → `example.example`). The corpus needs this for `.example` and `.test`. Bare-URL classification needs a separate "is this suffix listed" check, or `notes.txt` becomes a URL.
- **Limit of ICANN-only:** every site on a shared host such as `github.io` has the same registrable domain, so allow-listing one would allow all of them. The [URL Standard](https://url.spec.whatwg.org/#host-registrable-domain) (2026-12-08) gives `whatwg.github.io` its own registrable domain. Changing this needs the architect.

### Brand domains
- RBI told banks to move to `.bank.in` by 2025-10-31 ([circular](https://www.rbi.org.in/Scripts/NotificationUser.aspx?Id=12837), 2025-04-22; [Business Standard](https://www.business-standard.com/finance/news/rbi-asks-banks-to-complete-migration-to-bank-in-domain-by-october-31-2025-125042201515_1.html)). The circular text was read through a search extract, not the page itself.
- Checked live on 2026-12-23:

| Old address | Now ends at |
|---|---|
| `hdfcbank.com` | [hdfc.bank.in](https://www.hdfc.bank.in/) |
| `icicibank.com` | [icici.bank.in](https://www.icici.bank.in/) |
| `axisbank.com` | [axis.bank.in](https://www.axis.bank.in/) |
| `kotak.com` | [kotak.bank.in](https://www.kotak.bank.in/) |
| `sbi.co.in` | [sbi.bank.in](https://sbi.bank.in/) |
| `onlinesbi.sbi` | [onlinesbi.sbi.bank.in](https://onlinesbi.sbi.bank.in/) |

- [pnb.bank.in](https://pnb.bank.in/) also serves PNB's site. List both old and new domains for each bank, or genuine bank links will be flagged as impersonation.

### Risky TLDs
Use the Cybercrime Information Center tables, which rank TLDs by "phishing score" (phishing domains per 10,000 registered) and only include TLDs with at least 30,000 domains:
- [May–July 2026](https://www.cybercrimeinfocenter.org/phishing-activity-in-tlds-may-july-2026), top by score: icu, cfd, garden, help, cam, mom, boats, vu, xin, cyou, lat, sbs, live, autos, ink, pro, homes, hair, finance, win.
- [May 2025–April 2026](https://www.cybercrimeinfocenter.org/phishing-activity-in-tlds-may-april-2026) adds rest, mobi, qpon, best, top, wang and life.

Rank by score, not count. By count, `.com` is first in both periods. The union gives 27 entries, above the plan's minimum of 20.

### Confusables
- Current data is Unicode 18.0.0, dated 2026-08-06 ([confusables.txt](https://www.unicode.org/Public/security/latest/confusables.txt)). It has 6,712 mappings, of which 1,855 map to plain ASCII letters, digits, dots or hyphens.
- **Trap:** the data maps `m` → `rn`, `0` → capital `O`, `1` → `l` and `I` → `l`. Apply the skeleton to **both** the host and the brand domain, then lower-case. Comparing a host skeleton with a raw brand name never matches `paytm` or `amazon`.
- [UTS #39](https://www.unicode.org/reports/tr39/) (2026-08-27) also requires NFD normalisation and removal of default-ignorable characters. The engine does not normalise, so document that as a limitation.

### UPI handles
- NPCI's pages returned HTTP 403 to automated requests, so its list could not be read.
- [Google Pay Help](https://support.google.com/pay/india/answer/10331134?hl=en) (undated) confirms `@oksbi`, `@okhdfcbank`, `@okaxis` and `@okicici`. Handles for other apps were found only on third-party sites.
- Use the plan's fallback and mark the list "UNVERIFIED", or have the user open the NPCI page in a browser. The UPI rules are M2, so this does not block M1.

### Generated files
Tested: `dart format` rewraps a long generated list, but leaves a multi-line string unchanged. An in-memory sync test would therefore fail after formatting. Emit the data as multi-line strings, or one item per line with trailing commas.

## 5. M1-05 to M1-07: parsing and rules

### Dart `Uri` compared with browsers
Browser behaviour is from the [URL Standard](https://url.spec.whatwg.org/) (2026-12-08) and [UTS #46](https://www.unicode.org/reports/tr46/) (2026-08-31). The Dart column was tested.

| Input | Dart `Uri` | Browser |
|---|---|---|
| `https://a:b@c@evil.example/` | Throws `FormatException` | Host `evil.example` (last `@` wins) |
| `https:evil.example`, `https:/evil.example/` | Empty host | Host `evil.example` |
| `https://evil%2eexample/` | Host already decoded, so the evidence is lost | Decoded to `evil.example` |
| `https://sbi。co。in/` (U+3002) | Percent-encoded host | `sbi.co.in` |
| `https://ＳＢＩ.co.in/` (full-width) | Percent-encoded host | `sbi.co.in` |
| Tab inside the host | `%09` in the host | Tab removed |
| `sbi.co.in:443/x` | Scheme `sbi.co.in` | Not comparable: no scheme |
| `https://2130706433/`, `https://0x7f.1/` | Kept as text | `127.0.0.1` |
| `https://sbi.co.in\@evil.example/` | Host `sbi.co.in` | Host `sbi.co.in` |

- The last row matters: the real host is `sbi.co.in`, not `evil.example`. Contract §1.4 still wants `URL-USERINFO` to fire on it.
- The merged `Idna.toAscii` does not cover these cases. Tested: `sbi。co。in` becomes the single label `xn--sbicoin-8o3fc`, and `ＳＢＩ.co.in` becomes `xn--qh7coa2a.co.in`.
- A small mapping before `Idna` fixes them: U+3002, U+FF0E and U+FF61 → `.`; full-width ASCII → ASCII; drop U+00AD, U+200B and U+FEFF. These follow the [IDNA mapping table](https://www.unicode.org/Public/idna/latest/IdnaMappingTable.txt) (2026-06-29).
- IPv4 rules: a trailing dot is allowed, more than four parts fails, and a host whose last label is numeric must parse as IPv4 or be rejected.

**Existing defect in M1-03:** `Punycode.decode('-tda')` returns `ü`. [RFC 3492](https://www.rfc-editor.org/rfc/rfc3492) §6.2 (March 2003) consumes the delimiter only if characters came before it, so this input should fail. Low impact, a one-line fix, but the file is outside the M1-04..10 owned paths.

### Typosquat false positives (EN-5)
I ran the planned rule for 18 example brands against the top 100,000 sites in the [Tranco list](https://tranco-list.eu/list/79Z6X/1000000) (ID 79Z6X), giving 88,342 distinct names:

| Rule | Popular names flagged |
|---|---|
| As planned (≤ 2, or ≤ 1 under 5 characters) | 293 |
| Distance 1 only, names of 5+ characters | 8 |

- Three-letter brands at distance 1 are noisy: `sbi` matches 39 names (including `fbi` and `cbi`) and `pnb` matches 30 (including `bnb` and `fnb`).
- Five-letter brands at distance 2 are too: `kotak` 46, `apple` 37, `icici` 33, `irctc` 24, `paytm` 20 (including `party`).
- Distance 2 is cheap for longer names: 7 or fewer hits each for brands of 7+ letters.
- The real plan has at least 60 brands, so expect more. The finding is worth 45 points, enough for "caution" by itself.
- Chromium allows only one edit or one adjacent swap. It also ignores matches that differ only in the suffix, trailing digits, the first character or a hyphen ([source](https://chromium.googlesource.com/chromium/src/+/main/components/lookalikes/core/lookalike_url_util.cc), main branch, undated).

Suggested rule: under 5 characters, no distance check (use confusables and brand-in-subdomain instead); 5–6 characters, distance 1; 7 or more, distance 2. Two consequences: the plan's `paytrn vs paytm` test is distance 2, so it would have to be caught by the `m` → `rn` skeleton; and "short label distance 1 only" would change. **This changes EN-5, so it needs approval.**

### Other heuristic references
- [Chromium IDN policy](https://chromium.googlesource.com/chromium/src/+/main/docs/idn.md) (main branch, undated): Latin, Cyrillic and Greek must not mix, which supports `URL-IDN-MIXED-SCRIPT`. It also handles names written wholly in look-alike Cyrillic; our mixed-script rule misses those, so `URL-CONFUSABLE-BRAND` must catch them.
- [Unit 42](https://unit42.paloaltonetworks.com/qr-codes-as-attack-vector/) (2026-02-13): malicious QR codes use shorteners, in-app deep links and direct app downloads. This supports `URL-SHORTENER`, `PAY-DEEPLINK` and `URL-APK-DOWNLOAD`.
- [Unit 42](https://unit42.paloaltonetworks.com/qr-code-phishing/) (2025-04-01): QR phishing often uses open redirects on legitimate sites. No current rule looks for a full URL inside a query value. Candidate for a later ruleset, not M1.

## 6. Android and camera (M4, for information)

- Google Play has required target API 36 for new apps and updates since 2026-08-31 ([Android docs](https://developer.android.com/google/play/requirements/target-sdk), updated 2026-12-22). Flutter 3.47 already uses compile and target 36, minimum 24. The app is not going on Play, so this is only a baseline.
- `mobile_scanner` needs minimum SDK 23 and compile SDK 36, and declares the `CAMERA` permission itself with the camera marked optional ([Gradle file](https://github.com/juliansteenbakker/mobile_scanner/blob/develop/android/build.gradle.kts), [manifest](https://github.com/juliansteenbakker/mobile_scanner/blob/develop/android/src/main/AndroidManifest.xml), repository default branch).
- 7.5.2 is tagged with an Android fix for the camera binding after stop, but was not on pub.dev when checked. `^7.5.1` will pick it up. 8.0.0-beta.1 (2026-12-12) removes deprecated APIs; do not use it ([changelog](https://github.com/juliansteenbakker/mobile_scanner/blob/develop/CHANGELOG.md)).
- iOS is out of scope for this project. For reference, 8.0 raises the minimum to iOS 13.
- **Release risk:** Android developer verification began in four countries on 2026-09-30, and Google plans to extend it globally in 2027 ([Android docs](https://developer.android.com/developer-verification)). India is not in the first group. GitHub-distributed APKs may later need registration. Google offers free limited-distribution accounts for up to 50 devices.

## Facts, inferences and unknowns
- **Facts:** versions, advisories, SHAs, file contents, `Uri` and `Idna` behaviour, live redirects and false-positive counts.
- **Inferences:** the engine is not exposed to the TLS advisory; 3.47.9 is low-churn; NDK download risk; typosquat noise grows with more brands.
- **Unknowns:** the current NPCI handle list; the full RBI circular text; whether 3.47.9 passes this repo's checks (nothing was installed); official domains for brands not listed above.

## Recommendations for the brief
1. **Adopt** (coordinator, before the brief): move Flutter to 3.47.9 locally, in `ci.yml`, and in the plan and `AGENTS.md`, then re-run `A-ALL`. Fixes GHSA-frr6-h895-5pxp. Do not move to 3.50.x in M1.
2. **Adopt:** in M1-05, take scheme, userinfo, host and port from the raw string; never read the host from `Uri`. Test every row of the section 5 table.
3. **Adopt:** before calling `Idna`, map U+3002, U+FF0E and U+FF61 to `.`, full-width ASCII to ASCII, and drop U+00AD, U+200B and U+FEFF. Test `sbi。co。in` and `ＳＢＩ.co.in`.
4. **Adopt:** use the PSL dated 2026-12-22 (`fe28800c`), convert its non-ASCII rules to ASCII, apply the default `*` rule, and leave out the four `uk.com` test cases with a comment. Write the `kawasaki.jp` and `co.in` cases by hand.
5. **Adopt:** list both old and `.bank.in` domains for each bank, and confirm each one live. Leave out anything unconfirmed.
6. **Adopt:** apply the confusable skeleton (Unicode 18.0.0) to both host and brand, then lower-case. Test an all-Cyrillic look-alike as well as `rn` for `m`.
7. **Adopt:** generate data as multi-line strings so `dart format` cannot break the sync test. Take risky TLDs from the two Cybercrime Information Center tables, by score. Mark UPI handles "UNVERIFIED".
8. **Consider** (needs approval, changes EN-5): no distance check under 5 characters, distance 1 for 5–6, distance 2 for 7+. If not approved, build EN-5 as written and add `party.example`, `fbi.example` and `kodak.example` to the corpus as known false positives.
9. **Consider:** fix the leading-hyphen case in `Punycode.decode`, with a test, as a separate small commit; pin CI to `ubuntu-26.04`.
10. **Ignore:** `test` 1.34, `mobile_scanner` 8 beta, and third-party punycode or PSL packages.
