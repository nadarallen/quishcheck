# Implementation plan: quishcheck v1

Status: **Proposed**, planned by Claude (architect) on 2026-12-16. Not yet handed to Antigravity. The user must approve ADRs 0001 and 0002 and answer, or accept the defaults for, D1–D5 first.
Read first: `AGENTS.md`, `docs/PROJECT_BRIEF.md`, `docs/REQUIREMENTS.md`, `docs/ARCHITECTURE.md`, `docs/API_CONTRACTS.md`, `docs/decisions/0001-*.md`, `docs/decisions/0002-*.md`.

Work **milestone by milestone, task by task, in the order below**. Do not start a milestone until the previous one's exit gate is ticked.
**STOP at the end of each milestone. Do not start the next one, and do not push.**
Tick a task's checkbox only after its acceptance command has passed and its definition of done holds.

---

## Conventions used by every task

**Toolchain**: Flutter 3.47.4 / Dart 3.13.3 (`~/Apps/flutter/bin`). Gradle and AGP are whatever `flutter create` generates on that toolchain (Gradle 9.3.1, AGP 9.1.0, Kotlin 2.4.0).

**Acceptance commands**

| Name | Command | What it does |
|---|---|---|
| `A-ENG` | `cd packages/quish_engine && dart pub get && dart format --output=none --set-exit-if-changed . && dart analyze --fatal-infos && dart test` | Engine format, analyze and tests |
| `A-ENG-COV` | `cd packages/quish_engine && dart run coverage:test_with_coverage && dart run ../../tool/coverage_gate.dart coverage/lcov.info 90` | Engine tests with the 90 % coverage gate |
| `A-APP` | `flutter pub get && dart format --output=none --set-exit-if-changed . && flutter analyze --fatal-infos && flutter test` | App format, analyze and tests (run from the repo root) |
| `A-APP-COV` | `flutter test --coverage && dart run tool/coverage_gate.dart coverage/lcov.info 60 --exclude '.g.dart'` | App tests with the 60 % coverage gate. **From M3.** |
| `A-GEN` | `dart run build_runner build --delete-conflicting-outputs && git diff --exit-code -- '*.g.dart'` | Generated code is up to date. **From M3-02.** |
| `A-BAN` | `bash tool/banned_apis.sh` | Banned APIs and import boundaries (ARCHITECTURE §3) |
| `A-KT` | `cd android && ./gradlew testDebugUnitTest` | Kotlin JVM unit tests. **From M4-02.** |
| `A-APK` | `flutter build apk --release` | Release APK. Debug-signed locally unless the `QC_*` signing env vars are set. |
| `A-ALL` | `A-ENG` + `A-APP` + `A-BAN` + `A-APK`, plus whichever of `A-ENG-COV`, `A-APP-COV`, `A-GEN` and `A-KT` exist by that task | Everything |

The brief's `dart format --set-exit-if-changed .` is used with `--output=none`, so that the check never rewrites files.

**Local APK build on this host**: the machine has about 7 GB of RAM. Gradle daemons were killed during the architect's scratch builds. If that happens, set `org.gradle.jvmargs=-Xmx2G` in `android/gradle.properties` and retry with other heavy apps closed, then try `--no-daemon`. If it still fails, write "A-APK UNVERIFIED locally (daemon killed)" in the commit message, and CI becomes the authority.

**Definition of done (applies to every task, on top of the task's own DoD)**
1. Every unit test listed exists under the given name, asserts what is described, and passes. Tests never touch the real network or a real camera. They use fakes, `NativeDatabase.memory()`, and loopback servers only in M5 tests.
2. The acceptance command passes with zero analyzer issues (infos are fatal).
3. No secrets, no real personal data, and **no live malicious URLs**. The corpus uses synthetic hosts (SEC-8).
4. Only allowlisted dependencies (`AGENTS.md` §4).
5. `README.md` and the relevant `docs/` file are updated when behaviour, commands or contracts change. A contract change goes into `docs/API_CONTRACTS.md` **first**, in its own commit.
6. One commit per task, in the form `type(scope): <TASK-ID> <summary>` (for example `feat(engine): M1-06 add URL structure rules`), with the task's checkbox ticked in the same commit. Never push.

**Test layout**
- Engine tests live in `packages/quish_engine/test/` (`rules/`, `corpus/`, `fuzz_test.dart`, `bench_test.dart`, `purity_test.dart`).
- App tests mirror `lib/` under `test/`.
- The on-device smoke test is in `integration_test/`.
- Kotlin JVM tests are in `android/app/src/test/kotlin/`.

---

## Open decisions (the user's to answer; do not guess, implement the default)

| ID | Question | Affects | Default until answered |
|---|---|---|---|
| D1 | Licence? | M0-01, DL-4 | **MIT**. The bundled PSL stays MPL-2.0 and the confusables keep the Unicode License, both noted in `THIRD_PARTY_NOTICES.md`. |
| D2 | Android `applicationId`, and so the public package name? | M0-01, release | `io.github.nadarallen.quishcheck` |
| D3 | Keep opt-in redirect expansion in v1? (The critique said cut it; the brief keeps it.) | M5 | **Keep** (ADR 0002). If M5 goes over 3 days, stop and ask. |
| D4 | When does implementation start, relative to the owner's other projects? | all | Docs only until the user or coordinator says "start M0". |
| D5 | GitHub repo creation and first push? | M0-04 CI, M6 release | The user creates the public repo and pushes. Antigravity never creates remotes or pushes. |

User-only tasks (never done by Antigravity):
- **U-1**: generate the release keystore and back it up offline (see M6-01).
- **U-2**: add the four GitHub secrets.
- **U-3**: push `main` and the `v1.0.0` tag.
- **U-4**: hand-write the exercise rule (M6-04).

---

## Milestone overview

| Milestone | Scope | Tasks | Exit gate |
|---|---|---|---|
| M0 | Scaffold, workspace, tooling, CI | 4 | `A-ALL` green locally, and `ci.yml` present and reviewed |
| M1 | Engine: model, URL parsing, URL rules, lists, corpus, CLI | 10 | `A-ENG-COV` ≥ 90 %, ≥ 100 URL corpus cases, fuzz 20k green |
| M2 | Engine: UPI, payment deep links, other payloads | 4 | ≥ 150 corpus cases (≥ 30 UPI), engine tagged 1.0.0 in pubspec |
| M3 | App core: shell, Drift, verdict, history, lists, settings, privacy guard | 6 | `A-APP-COV` ≥ 60 %, the no-network test green, QA review |
| M4 | Inputs: scanner, share text, share image, Android hardening | 4 | Manual on-device check recorded, `A-KT` green, QA review |
| M5 | Opt-in redirect expansion | 5 | SSRF test matrix green, QA security review |
| M6 | Release, threat model, README and media, LEARNING | 5 | Signed release workflow dry-run documented, final QA |
| **Total** | | **38** | |

---

# M0: Scaffold, workspace, tooling, CI

### [ ] M0-01 Flutter scaffold and repo hygiene
- Requirements: NF-8, NF-9, SEC-1, SEC-2, DL-4.
- Files (owned):
  - `pubspec.yaml`, `analysis_options.yaml`, `.gitignore`
  - `lib/main.dart`, `test/app_boots_test.dart`
  - `android/**`
  - `LICENSE`, `README.md` (stub), `.tool-versions`
- Behaviour:
  - Run `flutter create --org io.github.nadarallen --project-name quishcheck --platforms android .` in the repo. It must not overwrite `docs/`, `AGENTS.md`, `CLAUDE.md` or `t3.json`, so check `git status` afterwards.
  - Delete the counter demo, and make `main.dart` show a placeholder `MaterialApp` titled "quishcheck".
  - `analysis_options.yaml`: include `package:flutter_lints/flutter.yaml`. Under `analyzer.language`, set `strict-casts`, `strict-inference` and `strict-raw-types` to true. Exclude `**/*.g.dart` and `build/**`.
  - `.gitignore`: add `key.properties`, `*.jks`, `*.keystore`, `coverage/`, `android/app/release/` and `*.apk`.
  - `AndroidManifest.xml`: `android:allowBackup="false"`, plus a `dataExtractionRules` XML and a `fullBackupContent` XML that exclude everything (SEC-2). The label is "quishcheck". No permissions yet.
  - `LICENSE` is MIT (D1), with "Copyright (c) 2026 quishcheck contributors" (no personal name unless the user supplies one).
  - `.tool-versions` (or a README line) pins `flutter 3.47.4`.
- Unit tests:
  - `test/app_boots_test.dart::app boots and shows title`
- Edge cases: confirm `minSdk` is Flutter's default, and record the actual number in `docs/ARCHITECTURE.md` §7.
- Acceptance: `A-APP` + `A-APK`.
- DoD: `git status` shows no changes to docs, AGENTS.md, CLAUDE.md or t3.json, apart from the plan tick and the ARCHITECTURE minSdk line.

### [ ] M0-02 Engine package and pub workspace
- Requirements: EN-15, NF-3.
- Files (owned):
  - `packages/quish_engine/**` (`pubspec.yaml`, `analysis_options.yaml`, `lib/quish_engine.dart`, `lib/src/version.dart`, `test/purity_test.dart`, `test/smoke_test.dart`)
  - the root `pubspec.yaml` (`workspace:` and the path dependency)
- Behaviour:
  - Root `pubspec.yaml`: `workspace: [packages/quish_engine]`, and `quish_engine` as a dependency. The engine pubspec has `resolution: workspace`.
  - Engine `pubspec.yaml`: `environment: sdk: ^3.13.0`, **no `dependencies`**, and dev_dependencies `test`, `lints` and `coverage`.
  - `lib/quish_engine.dart` exports the public API from `docs/API_CONTRACTS.md` §1.1–1.2 as stubs: `analyze` returns a `text` report with `TXT-PLAIN`. `engineVersion = '0.1.0'`, `rulesetVersion = '2026.12.0'`.
- Unit tests:
  - `purity_test.dart::engine lib imports only allowed dart: libraries`: scans every `lib/**.dart` for `import`/`export` and fails on `dart:io`, `dart:ffi`, `dart:isolate`, `dart:html` or `package:flutter`, or on any `package:` other than `quish_engine`.
  - `smoke_test.dart::analyze never throws on empty string`
  - `smoke_test.dart::versions are non-empty`
- Acceptance: `A-ENG` + `A-APP`.

### [ ] M0-03 Tooling scripts
- Requirements: NF-3, NF-4, SEC-3, DL-1.
- Files (owned): `tool/coverage_gate.dart`, `tool/banned_apis.sh`, `test/tool/coverage_gate_test.dart`.
- Behaviour:
  - `coverage_gate.dart <lcov> <minPercent> [--exclude <substr>]...`:
    - It is pure Dart with no dependencies.
    - It sums `LF`/`LH` over the files that aren't excluded and prints `coverage: 92.31% (min 90)`.
    - It exits `1` below the minimum and `2` on a missing file or bad arguments.
    - Its core is an importable function `CoverageResult computeCoverage(String lcov, List<String> excludes)`.
  - `banned_apis.sh` (bash, `set -euo pipefail`, uses `grep -rnE`) fails, listing the hits, when it finds:
    - `print(` or `debugPrint(` in `lib/` or `packages/quish_engine/lib/`
    - `package:http/` or `package:dio/` anywhere
    - `dart:io` in `lib/` outside `lib/net/`, `lib/data/db/` and `lib/platform/` (the DB opener and the exporter need `File`)
    - `HttpClient`, `Socket`, `SecureSocket`, `RawSocket` or `InternetAddress` outside `lib/net/`
  - The architecture test re-checks all of this precisely.
- Unit tests (`coverage_gate_test.dart`):
  - `computes percentage over LF/LH`
  - `excludes files by substring`
  - `zero lines found yields 0 not NaN`
- Acceptance: `A-APP` + `A-BAN`.

### [ ] M0-04 CI workflow
- Requirements: DL-1, SEC-6, NF-9.
- Files (owned): `.github/workflows/ci.yml`, `.github/dependabot.yml`.
- Behaviour:
  - Trigger on `push` to `main`, on `pull_request`, and on `workflow_dispatch`. Set `permissions: contents: read` and `concurrency` to cancel in-progress runs for the same ref.
  - One job, `ubuntu-latest`, with a 30-minute timeout. Its steps:
    1. `actions/checkout`
    2. `actions/setup-java` (Temurin 17)
    3. `subosito/flutter-action` with `flutter-version: 3.47.4` and `cache: true`
    4. `flutter pub get`
    5. `A-BAN`
    6. the `dart format` check
    7. `flutter analyze --fatal-infos`
    8. `A-ENG-COV` (with a placeholder threshold of 0 until M1-09 raises it to 90)
    9. `flutter test`
    10. `flutter build apk --release`
    11. `actions/upload-artifact`: the APK, with a 7-day retention
  - **Pin every action by full commit SHA**, with the version in a trailing comment. Look up each SHA with `gh api repos/<owner>/<repo>/git/ref/tags/<tag>`, and record the lookup command in the commit message.
  - `dependabot.yml`: the `github-actions` ecosystem, weekly.
- Tests: none in Dart. Acceptance runs every CI step locally in order. `actionlint`, if it's installed, must pass. Otherwise write "actionlint UNVERIFIED".
- Acceptance: `A-ALL`. Real CI stays green-UNVERIFIED until the user pushes (D5).
- **Exit gate M0:** `A-ALL` green, the workflow reviewed by the coordinator. **STOP.**

---

# M1: Engine (model, URL)

### [ ] M1-01 Report model, catalogue, scoring
- Requirements: EN-12, EN-13, EN-15.
- Files (owned): `packages/quish_engine/lib/src/model/*.dart`, `lib/src/rules/catalog.dart`, `lib/src/scoring.dart`, `test/model_test.dart`, `test/scoring_test.dart`.
- Behaviour:
  - Implement the types in API_CONTRACTS §1.2 as immutable `final class`es with `==`/`hashCode`.
  - `toJson`/`fromJson` use `"schema": 1`. The enums serialise to their `name`.
  - `catalog.dart` is a `const Map<String, RuleMeta>` holding every rule ID in §1.4: severity, weight, suppressible, title and explanation template.
  - `scoring.dart` provides `({int score, Verdict verdict}) score(List<Finding>)`, and the sort order is severity desc, then ruleId asc.
- Unit tests:
  - `report json round-trips exactly`
  - `fromJson rejects unknown schema with FormatException`
  - `score caps at 100`
  - `any critical forces dangerous even at score 0-weight sum`: a critical finding with an overridden weight of 0 still gives `dangerous`
  - `bands: 19 noFlags, 20 caution, 49 caution, 50 dangerous`
  - `catalog contains every rule id listed in API_CONTRACTS`: the test holds a literal copy of the ID list
  - `findings sorted by severity then id`
- Acceptance: `A-ENG`.

### [ ] M1-02 Sanitise and classify
- Requirements: IN-6, EN-1, EN-8.
- Files (owned): `lib/src/pipeline/sanitize.dart`, `lib/src/pipeline/classify.dart`, `test/pipeline/sanitize_test.dart`, `test/pipeline/classify_test.dart`.
- Behaviour:
  - Truncate to 4,096 UTF-16 code units, without splitting a surrogate pair (`INPUT-TOO-LONG`).
  - Detect bidi and controls (`INPUT-BIDI-CONTROL`, with an escaped code point such as `U+202E` as the evidence), then trim.
  - Classify, case-insensitively by prefix:
    - `upi://pay` → upi
    - `upi://` (other), `tez:`, `phonepe:`, `paytmmp:`, or `intent:` containing `upi`/`pay` → paymentDeepLink
    - `sms:`/`smsto:` → sms
    - `tel:` → tel
    - `mailto:` → email
    - `WIFI:` → wifi
    - an explicit scheme, or bare `host.tld[/...]` that parses with a known public suffix → url
    - otherwise text
- Unit tests:
  - `truncates at 4096 without splitting surrogate`
  - `flags U+202E with escaped evidence`
  - `newline and tab are not controls`
  - `classifies each kind` (parametrised: at least 2 inputs per kind)
  - `bare domain is url`, for example `sbi-kyc.example`
  - `"hello world" is text`
  - `UPI scheme is case-insensitive`
- Acceptance: `A-ENG`.

### [ ] M1-03 Punycode and IDNA (subset)
- Requirements: EN-3.
- Files (owned): `lib/src/idna/punycode.dart`, `lib/src/idna/idna.dart`, `test/idna/punycode_test.dart`, `test/idna/idna_test.dart`.
- Behaviour:
  - RFC 3492 `encode` and `decode`, with overflow checks that throw a private `PunycodeException`, which the caller turns into "undecodable".
  - `Idna.toUnicode(host)` / `toAscii(host)` work per label: lower-case ASCII, decode `xn--`, and NFC is **not** applied (document this as a limitation in the engine README).
  - A label that fails to decode stays as-is and is flagged by `URL-IDN-PUNYCODE` with the evidence "undecodable".
- Unit tests:
  - `RFC 3492 section 7.1 vectors decode and encode` (all of them)
  - `invalid punycode does not throw from Idna`
  - `mixed ascii and xn labels`
  - `uppercase XN-- prefix handled`
- Acceptance: `A-ENG`.

### [ ] M1-04 Bundled data pipeline and PSL lookup
- Requirements: EN-4, EN-5, DL-4.
- Files (owned):
  - `packages/quish_engine/data/*`, including `data/SOURCES.md`
  - `tool/gen_data.dart` (inside the engine package: `packages/quish_engine/tool/gen_data.dart`)
  - `lib/src/data/*.g.dart`, `lib/src/psl.dart`
  - `test/data_sync_test.dart`, `test/psl_test.dart`
- Behaviour:
  - Download the PSL once by hand (a manual, one-time fetch; note the date and commit in `SOURCES.md`), and keep only the ICANN section.
  - Hand-curate the following. The data must be factual; never invent a brand's domain. If you can't verify a domain, leave it out and add it to `SOURCES.md` → "Unverified, excluded".
    - `brands.json`: ≥ 60 entries. It must include SBI, HDFC, ICICI, Axis, Kotak, PNB, Paytm, PhonePe, Google Pay, BHIM/NPCI, Amazon, Flipkart, India Post, IRCTC, Income Tax e-filing, EPFO, Aadhaar/UIDAI, WhatsApp, Google, Microsoft, Apple, PayPal and Netflix.
    - `shorteners.txt`: ≥ 30.
    - `risky_tlds.txt`: ≥ 20, citing one public abuse report in `SOURCES.md`.
    - `lure_keywords.json`: `{url: [...], upi: [...]}`.
    - `upi_handles.txt`: from NPCI's public list of UPI apps and handles, with the URL and access date. If it isn't verifiable, mark it "UNVERIFIED list" in SOURCES.md.
    - `confusables_subset.txt`: Latin look-alikes from Unicode `confusables.txt`.
  - `gen_data.dart` reads `data/` and writes the `const` Dart files to `lib/src/data/`, each starting with a `// GENERATED` header.
  - `Psl.registrableDomain(asciiHost)` returns the eTLD+1 using the ICANN rules, including `*.` wildcards and `!` exceptions, or `null` for a bare suffix or an IP.
- Unit tests:
  - `generated data is in sync with data/`: runs the generator in memory and compares the output
  - `psl: test_psl.txt ICANN cases` (≥ 40 cases copied with attribution, for example `www.example.co.in` → `example.co.in`, `a.b.kawasaki.jp` wildcard, the `!city.kawasaki.jp` exception)
  - `brands have unique ids and non-empty officialDomains`
  - `every official domain is a registrable domain per PSL`
- Acceptance: `A-ENG`.

### [ ] M1-05 URL parser
- Requirements: EN-2, EN-3.
- Files (owned): `lib/src/url/parsed_url.dart`, `lib/src/url/ip_literal.dart`, `test/url/parsed_url_test.dart`, `test/url/ip_literal_test.dart`.
- Behaviour:
  - `ParsedUrl.tryParse(String)` handles:
    - a missing scheme, by assuming `https` and setting `schemeAssumed = true`
    - backslashes, which become `/` (the way browsers treat them), with `hadBackslash = true` recorded
    - userinfo extracted from the **raw** string, before `Uri` normalises it
    - host and port
    - `asciiHost`, `unicodeHost` and `registrableDomain`
    - `labelsLeftOfRegistrable`
    - `IpLiteral.parse(host)`, which accepts dotted, single-integer decimal, octal `0177.0.0.1`, hex `0x7f.1`, short forms `127.1`, and bracketed IPv6. It returns the canonical address string.
- Unit tests:
  - `parses userinfo trick https://sbi.co.in@evil.example/`
  - `backslash treated as slash`
  - `ip literal forms canonicalise to 127.0.0.1` (parametrised, ≥ 6 forms)
  - `ipv6 bracketed`
  - `schemeAssumed for bare host`
  - `registrable domain for multi-level suffix`
  - `garbage returns null, never throws`
- Acceptance: `A-ENG`.

### [ ] M1-06 URL rules, group 1 (scheme, host, structure)
- Requirements: EN-2, EN-7.
- Files (owned): `lib/src/rules/url_basic_rules.dart`, `test/rules/url_basic_rules_test.dart`.
- Behaviour: implement `URL-SCHEME-DANGEROUS`, `URL-SCHEME-HTTP`, `URL-HOST-IP`, `URL-USERINFO`, `URL-NONSTD-PORT`, `URL-ENCODED-HOST`, `URL-DEEP-SUBDOMAINS`, `URL-LONG-HOST`, `URL-LURE-KEYWORDS` and `URL-APK-DOWNLOAD`, exactly as in API_CONTRACTS §1.4. Wire them into `analyze`.
- Unit tests: for **each** rule, `<RULE-ID> fires on <case>`, `<RULE-ID> does not fire on <case>`, and at least one edge case. Examples:
  - `.APK` in upper case
  - `.apk?x=1`
  - `:443` explicit is not non-standard
  - `%2e` in the host
- Acceptance: `A-ENG`.

### [ ] M1-07 URL rules, group 2 (IDN, lists, typosquat, brand)
- Requirements: EN-3..EN-6.
- Files (owned): `lib/src/rules/url_brand_rules.dart`, `lib/src/text/damerau.dart`, `lib/src/text/scripts.dart`, `test/rules/url_brand_rules_test.dart`, `test/text/damerau_test.dart`.
- Behaviour:
  - Implement `URL-IDN-PUNYCODE`, `URL-IDN-MIXED-SCRIPT`, `URL-CONFUSABLE-BRAND`, `URL-SHORTENER`, `URL-TLD-RISKY`, `URL-TYPOSQUAT`, `URL-BRAND-IN-SUBDOMAIN` and `URL-BRAND-IN-PATH`.
  - Script detection uses Unicode block ranges for Latin, Cyrillic, Greek and Armenian. Digits and hyphens are neutral.
  - Damerau–Levenshtein uses the optimal-string-alignment variant, with early exit above 2.
- Unit tests:
  - `typosquat: paytrn vs paytm`
  - `typosquat: exact official domain never fires`
  - `short label distance 1 only`
  - `mixed script: Cyrillic а in sbi label`
  - `confusable skeleton matches brand`
  - `brand in subdomain: sbi.co.in.kyc-update.example`
  - `brand in path: example.com/hdfc/login`
  - `official domain with brand keyword is clean`
  - plus a positive and a negative case for each rule
- Acceptance: `A-ENG`.

### [ ] M1-08 User lists and suppression
- Requirements: EN-14.
- Files (owned): `lib/src/lists.dart`, `lib/src/normalize.dart`, `test/lists_test.dart`.
- Behaviour:
  - `normalizeListValue` and `isValidVpa` per §1.3.
  - Deny → add `LIST-DENY`.
  - Allow → drop the suppressible findings and add `LIST-ALLOW`.
  - A value on both lists counts as deny. That should never happen, and the app prevents it.
- Unit tests:
  - `allow suppresses typosquat but not userinfo`
  - `deny forces dangerous`
  - `normalize host to registrable ascii`
  - `normalize vpa lowercases`
  - `invalid value returns null`
  - `allow match is exact registrable, not suffix`: allowing `example.com` doesn't cover `example.com.evil.test`
- Acceptance: `A-ENG`.

### [ ] M1-09 Golden corpus, fuzz, benchmark, coverage gate
- Requirements: NF-2, NF-3, NF-5, NF-6, SEC-8.
- Files (owned): `test/corpus/url.jsonl`, `test/corpus_test.dart`, `test/fuzz_test.dart`, `test/bench_test.dart`, `.github/workflows/ci.yml` (raise the engine gate from 0 to 90 only).
- Behaviour:
  - Corpus line: `{"id":"url-001","input":"…","kind":"url","verdict":"dangerous","mustInclude":["URL-USERINFO"],"mustExclude":[],"note":"…"}`. Have ≥ 100 URL cases, with every URL rule ID hit by ≥ 2 positive and ≥ 1 negative case. Use synthetic hosts only.
  - Fuzz:
    - seeded `Random(42)`, 20,000 inputs
    - random Unicode, plus mutations of the corpus inputs (insert, delete, swap, case-flip, percent-encode)
    - asserts there's no throw, `analyze(x) == analyze(x)`, `0 ≤ score ≤ 100`, and that the JSON round-trips
  - Benchmark: a 4 KB worst-case input, 200 runs. Assert the p95 is under 50 ms in the test (a loose CI budget), and print the p95.
- Unit tests:
  - `corpus: every case matches`
  - `corpus: every rule id has coverage` (reads the catalogue)
  - `fuzz: 20k inputs never throw and are deterministic`
  - `bench: p95 under budget`
- Acceptance: `A-ENG` + `A-ENG-COV` (≥ 90).

### [ ] M1-10 CLI
- Requirements: EN-16.
- Files (owned): `packages/quish_engine/bin/check.dart`, `test/cli_test.dart`, `packages/quish_engine/README.md`.
- Behaviour: as in API_CONTRACTS §1.5. The text output shows the verdict, the score and one line per finding. `--json` prints `toJson()`.
- Unit tests (run with `Process.run('dart', ['run', 'bin/check.dart', …])`):
  - `exit code 2 for dangerous`
  - `--json is valid json with schema 1`
  - `no args exits 64`
- Acceptance: `A-ENG` + `A-ENG-COV`.
- **Exit gate M1:** coverage ≥ 90 %, ≥ 100 URL corpus cases, and the coordinator has read the corpus summary. **STOP.**

---

# M2: Engine (UPI and other payloads)

### [ ] M2-01 UPI parser
- Requirements: EN-9.
- Files (owned): `lib/src/upi/upi_parser.dart`, `test/upi/upi_parser_test.dart`.
- Behaviour:
  - Parse `upi://pay?...` by hand. Don't rely on `Uri.queryParameters` alone, because it hides duplicates.
  - Keys are case-insensitive, and values are percent-decoded. Invalid percent-encoding means malformed.
  - Fill `UpiPayment` (API_CONTRACTS §1.2) and its `duplicateKeys`.
- Unit tests:
  - `parses full pay uri`
  - `detects duplicate pa`
  - `uppercase keys`
  - `plus sign and %20 in pn`
  - `bad percent-encoding is malformed`
  - `missing query`
- Acceptance: `A-ENG`.

### [ ] M2-02 UPI rules
- Requirements: EN-9.
- Files (owned): `lib/src/rules/upi_rules.dart`, `test/rules/upi_rules_test.dart`.
- Behaviour:
  - Implement `UPI-MALFORMED`, `UPI-DUPLICATE-PARAM`, `UPI-AMOUNT-PREFILLED`, `UPI-LURE-NOTE`, `UPI-BRAND-MISMATCH`, `UPI-UNKNOWN-HANDLE`, `UPI-PERSONAL-VPA` and `UPI-NON-INR`.
  - The explanations must teach. For example, for `UPI-AMOUNT-PREFILLED`: "UPI never needs you to scan a code or enter your PIN to *receive* money. A pre-filled amount means this code takes money from you."
- Unit tests: a positive and a negative case for each rule, plus:
  - `brand mismatch: pn=Amazon Refund pa=9876543210@ybl`
  - `brand ok: merchant VPA containing brand token`
  - `Hinglish lure: paisa milega`
  - `am=0 still counts as prefilled`
- Acceptance: `A-ENG`.

### [ ] M2-03 Payment deep links and other payloads
- Requirements: EN-10, EN-11.
- Files (owned): `lib/src/rules/payload_rules.dart`, `test/rules/payload_rules_test.dart`.
- Behaviour:
  - Implement `PAY-DEEPLINK`, `TXT-SMS-PREFILLED`, `TXT-TEL`, `TXT-WIFI-OPEN`, `TXT-EMAIL` and `TXT-PLAIN`.
  - For `intent://` URIs, parse `scheme=` and `package=` from `#Intent;…;end`.
- Unit tests:
  - `intent with upi scheme is payment deeplink`
  - `wifi nopass`
  - `wifi WPA is info-free`
  - `sms with body`
  - `smsto without body`
- Acceptance: `A-ENG`.

### [ ] M2-04 Corpus extension and engine 1.0.0
- Requirements: NF-5, EN-16.
- Files (owned): `test/corpus/upi.jsonl`, `test/corpus/payloads.jsonl`, `packages/quish_engine/pubspec.yaml` (version), `lib/src/version.dart`, `packages/quish_engine/README.md`, `packages/quish_engine/CHANGELOG.md`.
- Behaviour:
  - Total corpus ≥ 150, with ≥ 30 UPI cases and ≥ 10 for other payload kinds. Every rule is covered.
  - Bump `engineVersion` to `1.0.0`.
  - The README lists the rules table, the limitations (no NFC, no full UTS-46, heuristics) and how to run the CLI.
- Unit tests: the existing corpus tests now cover the new files.
- Acceptance: `A-ENG` + `A-ENG-COV`.
- **Exit gate M2:** coordinator review of the UPI explanations (tone, accuracy). **STOP.**

---

# M3: App core

### [ ] M3-01 App shell, router, theme, paste flow
- Requirements: IN-2, AP-10.
- Files (owned): `lib/main.dart`, `lib/app/**`, `lib/features/home/**`, `lib/features/check/**`, `lib/l10n/messages.dart`, `test/app/**`, `test/features/home/**`, `test/features/check/**`.
- Behaviour:
  - `ProviderScope` with the go_router routes in ARCHITECTURE §5, and a Material 3 light/dark theme that follows the system setting.
  - The home page has two actions, "Scan QR" (disabled until M4) and "Check text or link", plus a paste field.
  - `CheckController` (a `Notifier`) calls the engine with the lists from a provider, which is empty until M3-05.
  - `messages.dart` holds the fixed message IDs from API_CONTRACTS §5.
- Unit tests:
  - `check controller returns engine report`
  - `paste flow navigates to verdict`
  - `empty paste shows validation message`
  - `dark theme applies`
- Acceptance: `A-APP` + `A-BAN`.

### [ ] M3-02 Drift database and repositories
- Requirements: AP-4, AP-5, EX-6, SEC-2.
- Files (owned): `lib/data/db/**`, `lib/data/repositories/**`, `drift_schemas/**`, `build.yaml` (if needed), `test/data/**`.
- Behaviour:
  - Use the tables and settings from ARCHITECTURE §5.
  - `HistoryRepository`: `save`, `watchAll(query)`, `byId`, `delete`, `deleteAll`, `pruneOlderThan(days, now)`.
  - `ListsRepository`: `add(kind, value)` removes the value from the opposite list in the same transaction. It also has `remove` and `watch`.
  - `SettingsRepository`: typed getters with the defaults.
  - Export the schema to `drift_schemas/drift_schema_v1.json` with `dart run drift_dev make-migrations`, or the current equivalent; record the exact command in the README.
- Unit tests (`NativeDatabase.memory()`):
  - `save and read back report json`
  - `search by host and vpa`
  - `prune removes only older rows`
  - `retention 0 keeps all`
  - `adding to deny removes from allow`
  - `unique kind/value`
  - `settings defaults`
  - `history disabled → save is a no-op`
- Acceptance: `A-APP` + `A-GEN`.

### [ ] M3-03 Verdict page, guarded launcher, copy
- Requirements: AP-1, AP-2, AP-3, AP-6, AP-10.
- Files (owned): `lib/features/verdict/**`, `lib/platform/guarded_launcher.dart`, `test/features/verdict/**`, `test/platform/guarded_launcher_test.dart`.
- Behaviour:
  - Show:
    - a verdict banner (an icon **and** text, never colour alone)
    - the score
    - the target, with the registrable part in bold
    - the findings list, sorted and expandable, with the explanation and evidence
  - Actions: Copy, Open (http(s) only, via `ConfirmOpenDialog`; for `dangerous`, the "I understand" checkbox must be ticked before Open is enabled), Add to allow list, and Add to deny list.
  - **No Open action for UPI, payment deep links, tel, sms or wifi.**
  - `GuardedLauncher` wraps `url_launcher` behind an interface.
- Unit tests:
  - `guarded launcher refuses upi, intent, tel, javascript`
  - `open requires confirmation`
  - `dangerous requires checkbox`
  - `no open button for upi verdict`
  - `findings sorted and show evidence`
  - `semantics labels on actions`
  - `200% text scale no overflow` (uses `tester.binding.platformDispatcher.textScaleFactorTestValue`, or the 3.47 equivalent)
- Acceptance: `A-APP`.

### [ ] M3-04 History page and export
- Requirements: AP-4, AP-7.
- Files (owned): `lib/features/history/**`, `lib/platform/exporter.dart`, `test/features/history/**`.
- Behaviour:
  - List newest first, with search, a detail view that opens `/verdict/:id`, swipe-to-delete with undo, and "Delete all" with a confirm.
  - Export writes JSON (API_CONTRACTS §4) to the cache dir and shares it through `share_plus`, behind an `Exporter` interface. A warning dialog comes first.
- Unit tests:
  - `history lists newest first`
  - `search filters`
  - `delete all asks confirmation`
  - `export json matches contract v1` (uses a fake `Exporter` to capture the bytes)
  - `export shows warning first`
- Acceptance: `A-APP` + `A-APP-COV`.

### [ ] M3-05 Lists, settings and privacy pages
- Requirements: AP-5, AP-6, AP-8, EN-14.
- Files (owned): `lib/features/settings/**`, `lib/features/lists/**`, `lib/features/privacy/**`, `test/features/settings/**`, `test/features/lists/**`, `test/features/privacy/**`.
- Behaviour:
  - The lists page adds an entry through `normalizeListValue` (an invalid value shows an error) and removes entries.
  - Settings: history on/off, retention (7/30/90/365/forever), and expansion on/off. The expansion toggle stays **hidden until M5** behind `const kExpansionAvailable = false`.
  - The privacy page has static text that matches AP-8.
  - Lists feed `CheckController`.
- Unit tests:
  - `invalid list value rejected`
  - `allow list entry suppresses finding end-to-end`
  - `retention change persists`
  - `privacy page mentions no network by default`
- Acceptance: `A-APP` + `A-APP-COV`.

### [ ] M3-06 Privacy guard, architecture test, accessibility sweep
- Requirements: NF-1, SEC-3, AP-10.
- Files (owned): `test/privacy/no_network_test.dart`, `test/architecture_test.dart`, `test/a11y/**`.
- Behaviour:
  - `no_network_test`:
    - runs paste → verdict → save → history → detail inside `HttpOverrides.runZoned(createHttpClient: (_) => throw StateError('network'))`
    - with a `FakeHttpTransport` provider override that counts calls
    - asserts that there's no StateError and that the count is 0
  - `architecture_test` scans the imports per ARCHITECTURE §3.
  - a11y: `meetsGuideline(androidTapTargetGuideline)`, `labeledTapTargetGuideline` and `textContrastGuideline` on home, verdict and history.
- Acceptance: `A-APP` + `A-APP-COV` (≥ 60) + `A-BAN`.
- **Exit gate M3:** independent `qa-reviewer` review in `docs/progress/reviews/m3-app-core.md`. **STOP.**

---

# M4: Inputs

### [ ] M4-01 QR decoder, scan page, camera rationale
- Requirements: IN-1, AP-9, SEC-4.
- Files (owned): `lib/features/input/scan/**`, `lib/platform/qr_decoder.dart`, `android/app/src/main/AndroidManifest.xml` (the `CAMERA` permission only), `test/features/input/scan/**`.
- Behaviour:
  - `QrDecoder` has two members:
    - `Stream<String> detections`, implemented with `MobileScannerController(formats: [BarcodeFormat.qrCode])`
    - `Future<List<String>> analyzeImage(String path)`
  - The rationale screen appears once (setting `camera_rationale_seen`).
  - If permission is denied, show `E_CAMERA_DENIED` with a "Paste instead" button.
  - The first detection stops the camera and navigates to the verdict.
- Unit tests (with `FakeQrDecoder`):
  - `first detection navigates once` (it debounces duplicates)
  - `denied shows fallback`
  - `rationale shown only first time`
- Manual (record it in the commit): scan 3 printed or test QRs on a real device. Write UNVERIFIED if no device is available.
- Acceptance: `A-APP` + `A-APK`.

### [ ] M4-02 Share channel (text)
- Requirements: IN-3, SEC-5.
- Files (owned):
  - `android/app/src/main/kotlin/**` (`MainActivity.kt`, `ShareIntentHandler.kt`)
  - `android/app/src/main/AndroidManifest.xml` (intent filters, `singleTop`)
  - `android/app/build.gradle.kts` (only `testImplementation("junit:junit:4.13.2")` if it isn't already present)
  - `android/app/src/test/kotlin/**`
  - `lib/platform/share_channel.dart`
  - `lib/features/input/share/**`, `test/platform/share_channel_test.dart`, `test/features/input/share/**`
- Behaviour:
  - Implement API_CONTRACTS §2.
  - `ShareIntentHandler.parse(action, type, extras)` is pure Kotlin and returns a Kotlin data class that maps to the payload Map.
  - Kotlin truncates at 4,096.
  - Dart: `ShareChannel` (with `getInitialShare` and a `shares` stream) feeds `CheckController` with `source = share_text`.
- Unit tests:
  - Kotlin `ShareIntentHandlerTest`: `text plain extracts EXTRA_TEXT`, `falls back to subject`, `truncates and flags`, `unsupported mime yields error`.
  - Dart: `initial share routes to verdict`, `stream share while running routes to verdict` (using `TestDefaultBinaryMessengerBinding` mock handlers), `null initial share does nothing`.
- Manual: share a link from Chrome and from WhatsApp, and record the result.
- Acceptance: `A-APP` + `A-KT` + `A-APK`, and add `A-KT` to `ci.yml` in this commit.

### [ ] M4-03 Share channel (image) and multi-QR picker
- Requirements: IN-4, IN-5, SEC-4.
- Files (owned): the same Kotlin files as M4-02 (image branch), `lib/features/input/share/**`, `lib/features/input/picker/**`, matching tests.
- Behaviour:
  - Kotlin copies the `EXTRA_STREAM` content URI to `cacheDir/share/<uuid>.<ext>`, capped at 10 MB (anything larger is an error), and returns its path.
  - Dart calls `analyzeImage`, then `discardFile`.
  - 0 codes → `E_NO_QR`. More than 1 → a picker.
  - On start, files in `cacheDir/share` older than 1 h are deleted.
- Unit tests:
  - Kotlin: `image over 10MB rejected`, `discard refuses path outside share cache`
  - Dart: `zero codes shows E_NO_QR`, `two codes show picker`, `file discarded after decode`
- Acceptance: `A-APP` + `A-KT` + `A-APK`.

### [ ] M4-04 Android hardening review, ML Kit telemetry check, smoke test
- Requirements: SEC-2, SEC-4, SEC-5, NF-7, NF-10.
- Files (owned): `docs/research/android-hardening-m4.md`, `integration_test/app_smoke_test.dart`, `.github/workflows/ci.yml` (the manual-only `emulator` job), and `android/app/src/main/AndroidManifest.xml` (hardening fixes only).
- Behaviour:
  - Dump the merged manifest (`android/app/build/intermediates/merged_manifests/release/...`) and record:
    - every permission
    - every exported component
    - whether any `com.google.android.datatransport` or ML Kit telemetry service is present
  - If telemetry components are present, propose a removal (for example `tools:node="remove"`) **as a question in TASKS.md Blockers**. Do not apply it without approval.
  - Record the APK size.
  - The smoke test boots the app with overrides, pastes a userinfo URL, and asserts `dangerous`.
  - The CI `emulator` job runs only on `workflow_dispatch`, using `reactivecircus/android-emulator-runner` pinned by SHA.
- Acceptance: `A-ALL`. Run `flutter test integration_test` on an emulator or device if one is available; otherwise write UNVERIFIED.
- **Exit gate M4:** QA review in `docs/progress/reviews/m4-inputs.md`, covering the channel and the manifest. **STOP.**

---

# M5: Opt-in redirect expansion (ADR 0002)

### [ ] M5-01 Spike: IP pinning with SNI on dart:io
- Requirements: EX-3.
- Files (owned): `docs/research/expansion-pinning-spike.md`, `test/net/pinning_spike_test.dart` (kept as a regression test), `test/net/fixtures/` (a self-signed test cert and key generated **for tests only**, with CN=`pin.test`, and a README saying it's a test fixture).
- Behaviour:
  - Start an `HttpServer.bindSecure` on 127.0.0.1 with the fixture cert.
  - Connect through `HttpClient(context: SecurityContext()..setTrustedCertificatesBytes(fixtureCA))` with a `connectionFactory` that dials 127.0.0.1 while the URL host is `pin.test`.
  - Prove that SNI and certificate verification use `pin.test`, and that a wrong-host certificate fails.
  - Write up which approach works (ADR 0002 lists the candidates), or else the fallback.
  - **Timebox: 1 day.** If it fails, record it and use the fallback.
- Acceptance: `A-APP`. The spike document has an explicit "Chosen approach" line.

### [ ] M5-02 Address policy
- Requirements: EX-3.
- Files (owned): `lib/net/address_policy.dart`, `test/net/address_policy_test.dart`.
- Behaviour:
  - `AddressPolicy.isBlocked(InternetAddress)` covers every range in API_CONTRACTS §3.3, including unwrapping `::ffff:a.b.c.d`, `64:ff9b::a.b.c.d` and `2002:AABB:CCDD::`.
  - `AddressPolicy.forTests({allowLoopback: true})` exists for the M5 loopback tests only.
- Unit tests: `blocks <range>` for each range, with the first, middle and last address. Also:
  - `allows 8.8.8.8 and 2606:4700::1111`
  - `unwraps mapped`
  - `unwraps nat64`
  - `unwraps 6to4`
  - `metadata ip blocked`
- Acceptance: `A-APP` + `A-BAN`.

### [ ] M5-03 Safe transport and hop loop
- Requirements: EX-2..EX-5.
- Files (owned): `lib/net/safe_http_transport.dart`, `lib/net/resolver.dart`, `lib/features/expand/expansion_service.dart`, `lib/features/expand/models.dart`, `test/net/**`, `test/features/expand/expansion_service_test.dart`.
- Behaviour:
  - Implement API_CONTRACTS §3.1–3.2 with the approach chosen in M5-01.
  - The tests use loopback `HttpServer`s and a `FakeResolver` that maps names to 127.0.0.1 or to blocked IPs, with the test policy.
- Unit tests:
  - `follows 3 redirects then completes`
  - `stops at max hops`
  - `refuses redirect to 10.0.0.1 (blockedAddress)`
  - `refuses when any resolved address blocked`
  - `rebinding: second lookup returns private → blocked`
  - `refuses port 8080`
  - `stops at upi:// location (nonHttpLocation) and analyses it`
  - `HEAD 405 falls back to ranged GET`
  - `never reads body` (the server streams 10 MB; assert under 64 KB is received)
  - `per-hop timeout`
  - `total timeout`
  - `no cookie or referer sent`
  - `every hop has an engine report`
- Acceptance: `A-APP` + `A-APP-COV` + `A-BAN`.

### [ ] M5-04 Consent, settings toggle, result UI, persistence
- Requirements: EX-1, EX-5, EX-6, NF-1.
- Files (owned): `lib/features/expand/**` (UI), `lib/features/settings/**` (flip `kExpansionAvailable` to true), `lib/features/verdict/**` (the expand button only), `android/app/src/main/AndroidManifest.xml` (add `INTERNET`), and the matching tests.
- Behaviour:
  - The "Expand redirects" button appears only for URL verdicts **and** only when the setting is on.
  - `ConfirmExpandDialog` explains the trade-off and mints a single-use `ConsentToken` (60 s, bound to the URL).
  - The result view shows the hop list with status, address and per-hop verdict, plus the stop reason. If history is on, the result is saved to `expansion_json`.
- Unit tests:
  - `button hidden when setting off`
  - `expand without token throws ExpansionDisabled`
  - `token single use`
  - `token bound to url`
  - `result saved with history`
  - Extend `no_network_test` with `setting on but no consent → 0 transport calls`.
- Acceptance: `A-ALL`.

### [ ] M5-05 Expansion hardening pass
- Requirements: EX-2, EX-3, SEC-9.
- Files (owned): `docs/research/expansion-review-m5.md`, plus fixes in `lib/net/**` and `lib/features/expand/**`.
- Behaviour: check yourself against critique §4 (rebinding, IPv6 and mapped ranges, `0.0.0.0/8`, the metadata IP, leaks in logs) and ADR 0002. Fix any gaps, and list the residual risks for the threat model.
- Acceptance: `A-ALL`.
- **Exit gate M5:** QA **security** review in `docs/progress/reviews/m5-expansion.md`. **STOP.**

---

# M6: Release, documentation, interview readiness

### [ ] M6-01 Release signing and release workflow
- Requirements: DL-2, SEC-1, SEC-6, SEC-7.
- Files (owned): `android/app/build.gradle.kts` (signingConfigs only), `.github/workflows/release.yml`, `tool/verify_release.sh`, `docs/RELEASING.md`.
- Behaviour:
  - Gradle: if `QC_KEYSTORE_PATH` is set, create `signingConfigs.release` from the `QC_*` env vars and use it for `release`. Otherwise fall back to `debug` (local builds only).
  - `release.yml`:
    - runs `on: push: tags: ['v*']`, with `permissions: contents: write`
    - **its first step fails if any of `QC_KEYSTORE_BASE64`, `QC_KEYSTORE_PASSWORD`, `QC_KEY_ALIAS` or `QC_KEY_PASSWORD` is empty**
    - repeats the CI gates
    - decodes the keystore to `$RUNNER_TEMP/release.jks`
    - builds and renames the APK to `quishcheck-<tag>.apk`
    - runs `sha256sum` and `apksigner verify --print-certs` (from the build-tools path), and puts the output into the notes
    - creates the release with `gh release create "$TAG" … --verify-tag`
    - removes the keystore with `if: always()`
  - `RELEASING.md` gives the user's steps:
    - **U-1**: `keytool -genkeypair -v -keystore ~/quishcheck-release.jks -alias quishcheck -keyalg RSA -keysize 4096 -validity 10000`, done outside the repo. Back it up offline; losing it means users can't upgrade.
    - **U-2**: `base64 -w0 ~/quishcheck-release.jks | gh secret set QC_KEYSTORE_BASE64`, plus the three other secrets.
    - **U-3**: tag and push.
  - `verify_release.sh <apk> <sha256file>` checks the hash and prints the certificate's SHA-256.
- Tests: `bash -n` on the scripts, and `actionlint` if available.
- Acceptance: `A-ALL`. A local signed build with a **throwaway** keystore created in `$TMPDIR` (never committed) is verified with `apksigner verify`.

### [ ] M6-02 Threat model, security policy, notices
- Requirements: SEC-9, DL-4, AP-8.
- Files (owned): `docs/THREAT_MODEL.md`, `SECURITY.md`, `THIRD_PARTY_NOTICES.md`.
- Behaviour:
  - STRIDE-lite tables for the engine input, the share channel, local storage, expansion and the release supply chain (pinned actions, signing key custody).
  - The residual risks from M5-05.
  - The ML Kit telemetry finding from M4-04.
  - `SECURITY.md` explains how to report a vulnerability (GitHub private advisories) and the supported version.
- Acceptance: the docs are written and `A-APP` still passes.

### [ ] M6-03 README with screenshots and GIF
- Requirements: DL-3, SEC-7.
- Files (owned): `README.md`, `docs/media/**`, `tool/capture_media.sh`.
- Behaviour:
  - README sections:
    - a pitch (2 lines)
    - the GIF
    - 4–6 screenshots: home, a URL `dangerous` verdict, a UPI amount-prefill verdict, history, settings or privacy, and the expansion chain
    - "Download" (the Releases link), "Verify the APK" (checksum + certificate fingerprint, and the Play Protect warning), "Privacy"
    - "How it works" (a Mermaid diagram plus a rule-table link)
    - "Why not url.vet / generic scanners?", "Build from source" (the exact commands), "Testing" (coverage numbers), "Limitations", "License"
  - `capture_media.sh` uses `adb exec-out screencap -p` and `adb shell screenrecord --time-limit 20`, then `ffmpeg` to make a GIF under 5 MB at 360 px wide and 12 fps.
  - If no emulator or AVD exists, create one with `sdkmanager`/`avdmanager` (free) or ask the user to run the script on their phone. Mark that as user-assisted in TASKS.md.
- Acceptance: the images render on GitHub (relative paths), and the GIF is ≤ 5 MB.

### [ ] M6-04 docs/LEARNING.md (interview readiness) and the user exercise
- Requirements: DL-5.
- Files (owned): `docs/LEARNING.md`, `packages/quish_engine/lib/src/rules/exercise_rule.dart`, `packages/quish_engine/test/rules/exercise_rule_test.dart`.
- Behaviour:
  - `LEARNING.md` contains:
    - a 1-page system tour
    - per module, "what it does / key decision / what to say in an interview / where it could break"
    - a 30-minute reading path through the code
    - ≥ 25 Q&As (for example: Why a separate engine package? How does punycode work? Why HEAD then ranged GET? How do you stop DNS rebinding? Why Drift? How do you prove no network? How is the APK signed and why is the keystore never in git? What are the false-positive trade-offs?)
    - a "things I'd do next" list
  - The exercise: a spec plus **skipped** tests (`skip: 'U-4 exercise for the user'`) for `URL-HYPHEN-HEAVY` (a host label with ≥ 3 hyphens, low, suppressible). The stub returns no findings, and the rule is not registered in the catalogue until the user does it. Antigravity must **not** implement it.
- Acceptance: `A-ENG` (the skipped tests are allowed) + `A-APP`.

### [ ] M6-05 v1.0.0 release preparation
- Requirements: DL-1..DL-3.
- Files (owned): `pubspec.yaml` (version `1.0.0+1`), `CHANGELOG.md`, `docs/progress/TASKS.md`.
- Behaviour: run the full `A-ALL` with coverage, make sure every M-priority requirement is ticked or cut with the user's OK, and write the changelog. **Do not tag or push**: the user does U-3.
- Acceptance: `A-ALL` + `A-ENG-COV` + `A-APP-COV` + `A-GEN` + `A-KT`.
- **Exit gate M6:** final `qa-reviewer` review in `docs/progress/reviews/m6-release.md`, then the user pushes the tag. **STOP.**

---

## Task dependency order and owner roles (no two tasks own the same path at the same time)
- **M0 → M1 → M2:** engine tasks are serial. Owner: `implementation` (Antigravity), under `packages/quish_engine/**`.
- **M3 runs after M2:** M3 needs the engine to be 1.0.0. Owner: Antigravity, under `lib/**`, `test/**` and `drift_schemas/**`.
- **M4 after M3:** owns `android/**`, `lib/platform/**` and `lib/features/input/**`.
- **M5 after M4:** owns `lib/net/**`, `lib/features/expand/**`, and narrow edits to settings, verdict and the manifest. These are listed per task, and nothing else is writing to them at the time.
- **M6 after M5.**
- **Reviews:** `qa-reviewer` (Claude) writes only to `docs/progress/reviews/**`. The coordinator owns `docs/progress/TASKS.md`, `docs/REQUIREMENTS.md` and `docs/PROJECT_BRIEF.md`. The architect owns `docs/ARCHITECTURE.md`, `docs/API_CONTRACTS.md` and `docs/decisions/**`.
