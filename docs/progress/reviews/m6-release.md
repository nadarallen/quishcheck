# M6 Release & Documentation Review

Verdict: PASS WITH FIXES

## Findings

### Major
- `android/app/build.gradle.kts:31-67` — **Partial `QC_*` env vars silently fall back to debug signing.** `signingConfigs` only checks `QC_KEYSTORE_PASSWORD`, `QC_KEY_ALIAS`, and `QC_KEY_PASSWORD` inside `if (!keystorePath.isNullOrEmpty())`. If `QC_KEYSTORE_PATH` is unset or empty while one or more of the other `QC_*` variables are set, no `release` signing config is created and `buildTypes.release` silently signs with `signingConfigs.getByName("debug")`.
  - **Smallest fix:** Before `if (!keystorePath.isNullOrEmpty())`, check if any of `QC_KEYSTORE_PASSWORD`, `QC_KEY_ALIAS`, or `QC_KEY_PASSWORD` is non-empty when `QC_KEYSTORE_PATH` is null/empty, and throw `GradleException("Missing required signing environment variable: QC_KEYSTORE_PATH")`.

### Minor
- `README.md:52` — **Missing rule table (DL-3).** DL-3 requires a rule table in `README.md`, but line 52 only links to `packages/quish_engine/README.md`.
  - **Smallest fix:** Add a concise summary table of the rule categories/IDs in `README.md` under `## How it works` (keeping the link to `packages/quish_engine/README.md` for full details).

## Checks & Verification
- **Verified by inspection:**
  - `.github/workflows/release.yml`: All 4 signing secrets checked before use; actions pinned by full commit SHA; `permissions` default to `contents: read` with `contents: write` only on `release`; `sha256sum` output format is compatible with `sha256sum -c`; `Remove release keystore` uses `if: always()`; all `ci.yml` gates are present.
  - `tool/verify_release.sh` & `tool/capture_media.sh`: Variables are properly quoted, `set -euo pipefail` is set, and synthetic hosts (`.example`) are used.
  - `docs/THREAT_MODEL.md`, `README.md`, `SECURITY.md`, `LICENSE`, `THIRD_PARTY_NOTICES.md`: Offline-first, copy-only, no-logging, and open owner decisions (ML Kit `datatransport` / `ACCESS_NETWORK_STATE`, 78.1 MB APK vs 40 MB NF-7) are accurately documented without treating open decisions as decided.
  - `packages/quish_engine/lib/src/rules/exercise_rule.dart` & `packages/quish_engine/test/rules/exercise_rule_test.dart`: Exercise `URL-HYPHEN-HEAVY` is stubbed, not registered in `catalog.dart`, and all 5 tests are skipped with accurate assertions.
- **UNVERIFIED:**
  - `git diff 5dc2e33..HEAD` (`.git` gitfile points outside the sandbox).
  - Running `flutter analyze`, `flutter test`, `dart test`, `flutter build apk --release`, `verify_release.sh`, and `capture_media.sh` (no Flutter, Gradle, Android SDK, or device in sandbox).
  - Full line-by-line cross-check of `docs/LEARNING.md` (227 lines) against every referenced module.
