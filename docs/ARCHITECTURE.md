# Architecture: quishcheck

_Owner: architect. Status: **Proposed** (ADR 0001, ADR 0002), awaiting the user's approval. Keep it in step with the accepted ADRs in `docs/decisions/`._
Toolchain: Flutter **3.47.4** stable, Dart **3.13.3**, Android only. `flutter create` on this toolchain generates Gradle 9.3.1, AGP 9.1.0 and Kotlin 2.4.0. These were verified by a scratch scaffold on 2026-12-16.

## 1. Overview

```
            ┌─────────── Android (Kotlin, MainActivity) ───────────┐
 Share ───▶ │ ShareChannel: ACTION_SEND text/plain | image/*       │
            └──────────────┬───────────────────────────────────────┘
                           │ MethodChannel + EventChannel (docs/API_CONTRACTS.md §2)
┌──────────────────────────▼───────────────────────────────────────────────┐
│ Flutter app  (lib/)                                                      │
│  input/   ScanPage (mobile_scanner behind QrDecoder) · PastePage · share │
│  check/   CheckController (Riverpod) ──▶ quish_engine.analyze()          │
│  verdict/ VerdictPage (findings, copy, guarded open, lists, expand)      │
│  history/ Drift DB: checks, list_entries, settings                       │
│  expand/  ExpansionService ──▶ net/SafeHttpTransport (ONLY network code) │
│  settings/, privacy/                                                     │
└──────────────────────────┬───────────────────────────────────────────────┘
                           │ pure function call, no I/O
┌──────────────────────────▼───────────────────────────────────────────────┐
│ packages/quish_engine  (pure Dart, zero runtime deps)                    │
│  classify → parse (Uri + IDNA/punycode + PSL | UPI) → rules → score      │
│  data/ (generated const Dart): PSL, brands, shorteners, risky TLDs,      │
│        UPI handles, confusables subset, lure keywords                    │
│  bin/check.dart (CLI)                                                    │
└──────────────────────────────────────────────────────────────────────────┘
```

Data flow for one check:
1. An input arrives from scan, paste or share.
2. `CheckController.run(text, source)`.
3. `QuishEngine(lists).analyze(text)` returns a `CheckReport`.
4. `VerdictPage` renders it.
5. If history is enabled, `HistoryRepository.save(report, source)`.

The network is touched only when the user asks for expansion on a URL verdict with the setting enabled (ADR 0002).

## 2. Components and ownership

| Component | Responsibility | Tech | Path |
|---|---|---|---|
| Engine core | Classification, parsing, rules, scoring, report JSON | Dart 3.13, no deps | `packages/quish_engine/lib/` |
| Engine data | Bundled lists as generated `const` Dart, with sources in `data/SOURCES.md` | `tool/gen_data.dart` | `packages/quish_engine/data/`, `packages/quish_engine/lib/src/data/*.g.dart` |
| Engine CLI | `check` command (text and `--json`) | `dart:io` in `bin/` only | `packages/quish_engine/bin/check.dart` |
| Engine tests | Unit, golden corpus, fuzz, benchmark | `package:test` | `packages/quish_engine/test/` |
| App shell | `main.dart`, `ProviderScope`, router, theme | flutter_riverpod 3, go_router | `lib/main.dart`, `lib/app/` |
| Input | Scanner page, paste page, share intake | mobile_scanner 7 (behind `QrDecoder`) | `lib/features/input/` |
| Share channel (Dart) | Typed wrapper around the platform channel | `MethodChannel`/`EventChannel` | `lib/platform/share_channel.dart` |
| Share channel (Android) | Intent parsing, image copy to cache, size caps | Kotlin | `android/app/src/main/kotlin/**/MainActivity.kt`, `ShareIntentHandler.kt` |
| Verdict | Report rendering, copy, guarded open, list actions, expand trigger | url_launcher (http(s) only) | `lib/features/verdict/` |
| Persistence | Drift DB, DAOs, retention job, export | drift, drift_flutter | `lib/data/db/`, `lib/data/repositories/` |
| Expansion | Hop loop, consent check, result model | `dart:io` via `SafeHttpTransport` | `lib/features/expand/`, `lib/net/` |
| Settings and privacy | Toggles, retention, lists UI, privacy text | Riverpod | `lib/features/settings/`, `lib/features/privacy/` |
| CI and release | Workflows, coverage gate, checksum | GitHub Actions | `.github/`, `tool/` |

## 3. Module boundaries (enforced by `test/architecture_test.dart` and engine `test/purity_test.dart`)
- `packages/quish_engine/lib/**` may import only `dart:core`, `dart:collection`, `dart:convert`, `dart:math` and `dart:typed_data`, plus its own files. No `dart:io` and no `package:flutter`.
- `dart:io` may be imported only in `lib/net/**`, `lib/data/db/**` (DB file) and `lib/platform/**` (exporter, cache files). `HttpClient`, `Socket`, `SecureSocket`, `RawSocket` and `InternetAddress` may appear **only** in `lib/net/**`. No `package:http` or `package:dio` anywhere (they are not on the allowlist).
- `lib/net/**` is imported only by `lib/features/expand/**`.
- `print(` and `debugPrint(` are banned in `lib/**` and `packages/quish_engine/lib/**` (SEC-3). The CLI in `bin/` may use `stdout`.
- Generated files (`*.g.dart`) are committed, and CI fails if regenerating them produces a diff.

## 4. Engine design

Pipeline:
1. `sanitize`: cap at 4,096 characters, record a bidi or control finding, trim.
2. `classify`: decide the `PayloadKind`.
3. `parse`:
   - `ParsedUrl`: `Uri`, plus a host decoded through `Idna.toUnicode`, a PSL registrable domain, a port and userinfo.
   - `UpiPayment`: `pa`, `pn`, `am`, `cu`, `tn`, `mc`, `tr`, `mode`, duplicate keys, and a VPA split into local part and handle.
4. Run each `Rule` in a fixed order. Each one returns `List<Finding>`.
5. Apply the allow and deny lists.
6. Score and pick the verdict.

- Rules implement `abstract interface class Rule { String get id; Iterable<Finding> evaluate(RuleContext c); }`. `RuleContext` holds the parsed forms plus `RuleData`.
- The rule IDs and weights live in one table (`lib/src/rules/catalog.dart`), and `docs/API_CONTRACTS.md` §1.4 mirrors it. Changing a weight bumps `rulesetVersion`.
- Punycode (RFC 3492) and the PSL lookup (ICANN section with wildcard and exception rules) are implemented in-house and tested against the RFC 3492 §7.1 vectors and the PSL `test_psl.txt` cases (ICANN subset).
- Confusables: a subset of Unicode `confusables.txt` covering Latin look-alikes in Cyrillic, Greek and Armenian. Skeleton = map each char, then compare to brand domains.
- Determinism: no clocks, no randomness, no locale-dependent APIs. `toLowerCase()` is used only on ASCII after IDNA.
- Versions: `engineVersion` (semver of the package) and `rulesetVersion` (`YYYY.MM.N`) are stored with each history row.

## 5. App design
- **State:** Riverpod 3 without code generation (`Provider`, `NotifierProvider`, `AsyncNotifierProvider`). There is one `ProviderScope` override point for tests (DB in memory, a fake `QrDecoder`, a fake `ShareChannel`, a fake `HttpTransport`).
- **Navigation:** go_router routes are `/` (home: scan or paste), `/scan`, `/verdict` (`extra: CheckReport`, or `/verdict/:historyId`), `/history`, `/lists`, `/settings` and `/privacy`.
- **Scanner:** `QrDecoder` is an interface with `MobileScannerQrDecoder`, plus `analyzeImage(path)` for shared images. Tests use `FakeQrDecoder`. Camera code is not unit-tested, and widget tests cover the page through the fake.
- **Persistence (Drift, schema v1):**
  - `checks` (id, created_at_ms UTC, source, raw_input ≤ 4096, payload_kind, display_target, score, verdict, findings_json, engine_version, ruleset_version, expansion_json NULL). Indexes on `created_at_ms DESC` and `display_target`.
  - `list_entries` (id, kind `allow|deny`, value, created_at_ms, UNIQUE(kind, value)). Adding a value to one list removes it from the other, in one transaction.
  - `settings` (key PK, value TEXT). Keys and defaults:
    - `history_enabled=true`
    - `retention_days=90`
    - `expansion_enabled=false`
    - `camera_rationale_seen=false`
  - Schema dumps go in `drift_schemas/`, so later migrations get generated tests.
  - DB file: `getApplicationSupportDirectory()/quishcheck.sqlite`, excluded from backup (SEC-2).
- **Opening links (AP-2):** `GuardedLauncher.open(Uri)` refuses any scheme other than http(s). It always shows `ConfirmOpenDialog`, and for `dangerous` it needs the risk checkbox. It never calls `launchUrl` for `upi`, `intent`, `market` or `tel`, so those are copy-only. A unit test asserts it refuses them.
- **Share intake:**
  - On cold start, `ShareChannel.getInitialShare()`; while running, `ShareChannel.shares` (stream).
  - Text goes straight to `CheckController`.
  - An image goes to `QrDecoder.analyzeImage`, then the cache file is deleted. With 0 codes the user sees "No QR code found". With more than 1, a picker (IN-5).
- **Privacy guard (NF-1):**
  - The app is offline until consent. `HttpTransport` is injected, and the production implementation sits behind `ExpansionService`, which checks `expansion_enabled` **and** a per-call `ConsentToken`. The token is minted only by the confirm dialog.
  - `test/privacy/no_network_test.dart` runs the full scan → verdict → history flow inside `HttpOverrides.runZoned`, with a client that throws, and with a `FakeHttpTransport` that counts calls. It asserts 0.

## 6. Redirect expansion (summary; the full design is in ADR 0002 and the contract in API_CONTRACTS §3)
- Manual hop loop: `followRedirects=false`, `HEAD`, then `GET` + `Range: bytes=0-0` on 405 or 501. The body is never read: the response stream is cancelled after the headers.
- Per hop:
  1. Parse and check the scheme and port.
  2. `InternetAddress.lookup(host)`, and refuse if **any** address is blocked.
  3. Connect to the first allowed address through `HttpClient.connectionFactory`, with TLS SNI and certificate verification for the original host name.
- If pinning with SNI turns out not to be workable on `dart:io` (spike M5-01), the fallback is lookup-check, then a normal connect, then a re-check of the connected `socket.remoteAddress` before the request is sent. The residual TOCTOU (time-of-check to time-of-use) window is documented in the threat model.
- Blocked ranges: see API_CONTRACTS §3.3. IPv4-mapped (`::ffff:0:0/96`), NAT64 (`64:ff9b::/96`) and 6to4 (`2002::/16`) addresses are unwrapped and re-checked.
- `dart:io` sockets don't go through Android's Network Security Config, so cleartext `http` hops work with no manifest change. This is intentional, and it's documented.

## 7. Android specifics
- `applicationId`: `io.github.nadarallen.quishcheck` (D2). Permissions: `CAMERA`, `INTERNET` (SEC-4).
- `minSdk`: `24` (Flutter 3.47.4 default).
- `MainActivity` is `singleTop`. Intent filters are `MAIN/LAUNCHER`, `SEND text/plain` and `SEND image/*` (SEC-5). `onNewIntent` forwards to the EventChannel.
- `allowBackup=false`, `dataExtractionRules` and `fullBackupContent` exclude everything (SEC-2).
- Release signing: `android/app/build.gradle.kts` reads `QC_KEYSTORE_PATH`, `QC_KEYSTORE_PASSWORD`, `QC_KEY_ALIAS` and `QC_KEY_PASSWORD` from the environment. If they are absent, a local release build falls back to debug signing **and** the release workflow fails (it checks the secrets exist first).
- ML Kit: mobile_scanner 7 bundles the ML Kit barcode model, so scanning works offline. It is UNVERIFIED whether ML Kit's bundled `datatransport` sends usage telemetry. M4-04 inspects the merged manifest and APK and documents the result in the privacy screen and the README.

## 8. CI/CD
- `ci.yml` (push and PR):
  1. checkout
  2. Java 17 (Temurin)
  3. Flutter 3.47.4 (pinned action SHA)
  4. `flutter pub get`
  5. codegen-diff check
  6. `dart format` check
  7. `flutter analyze --fatal-infos`
  8. engine tests and coverage ≥ 90 %
  9. `flutter test --coverage` ≥ 60 % (excluding `*.g.dart`)
  10. the banned-API grep
  11. `flutter build apk --release` (debug-signed artifact, 7-day retention)
- `release.yml` (tag `v*`):
  1. Same gates.
  2. Decode the keystore from secrets into `$RUNNER_TEMP`.
  3. `flutter build apk --release`.
  4. `sha256sum`, and `apksigner verify --print-certs`. The output goes into the release notes.
  5. `gh release create` with the APK and `.sha256`.
  6. Delete the keystore file.
- The tag is pushed by the user. Antigravity never pushes.

## 9. Dependencies (allowlist; versions resolved on 2026-12-16 with Flutter 3.47.4)

| Dependency | Version | Kind | Why |
|---|---|---|---|
| flutter_riverpod | ^3.5.0 | app | state, test overrides (ADR 0001) |
| go_router | ^18.2.1 | app | declarative routes, `/verdict/:id` deep links |
| drift | ^2.36.0 | app | typed SQLite, migrations, schema tests (brief) |
| drift_flutter | ^0.3.1 | app | DB opening on Android (bundles sqlite3, so `sqlite3_flutter_libs` is EOL and not used) |
| path_provider | ^2.1.6 | app | DB location |
| mobile_scanner | ^7.5.1 | app | camera QR and `analyzeImage` |
| url_launcher | ^6.3.3 | app | guarded http(s) open only |
| share_plus | ^13.3.1 | app | export JSON through the share sheet (AP-7) |
| quish_engine | path | app | engine |
| flutter_lints | ^6.0.0 | dev | lints |
| drift_dev, build_runner | ^2.36.0, ^2.17.1 | dev | codegen |
| mocktail | ^1.0.5 | dev | fakes and mocks |
| integration_test | sdk | dev | on-device smoke test |
| test, lints, coverage | latest compatible at M0 | engine dev | engine tests and coverage |

Anything else needs an ADR and the user's approval. Explicitly banned: `http`, `dio`, `receive_sharing_intent`, `sqlite3_flutter_libs`, any `firebase_*`, `sentry*`, analytics or ads SDKs, and `permission_handler` (mobile_scanner handles the camera permission).

## 10. Testing strategy
- **Engine:**
  - unit tests per rule (positive, negative, edge)
  - RFC 3492 vectors and PSL vectors
  - golden corpus `test/corpus/*.jsonl` (≥ 150 synthetic cases; `{input, kind, verdict, mustInclude[], mustExclude[]}`)
  - seeded fuzz (20k)
  - a benchmark with a loose budget
  - a purity test (scans imports)
- **App:**
  - repository tests on `NativeDatabase.memory()`
  - Notifier tests
  - widget tests for every page with fakes
  - golden-free (no pixel goldens, which are flaky across hosts)
  - the privacy no-network test
  - an architecture test
  - an `integration_test/app_smoke_test.dart`, run on an emulator locally. CI runs it only on manual `workflow_dispatch`, with `reactivecircus/android-emulator-runner` pinned by SHA (optional job).
- **Kotlin:** the share handler's intent parsing is a pure function (`ShareIntentHandler.parse`) covered by JVM unit tests (`android/app/src/test`, JUnit 4, which is already on the Flutter Android classpath; UNVERIFIED until M4-02). It runs through `./gradlew testDebugUnitTest` in CI.
