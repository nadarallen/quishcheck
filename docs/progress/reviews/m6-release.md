# M6 Release & Documentation Review

First look result: passed with fixes (the current verdict is under "Third look").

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

## Second look

Second look result: passed with fixes (the current verdict is under "Third look").

Reviewed c658ac0 and a6b7b4e. SUMMARY: approve with fixes.

### First-look findings
- Partial `QC_*` variables signing with the debug key: fixed in code, `android/app/build.gradle.kts:37-41` (by inspection, Gradle not run).
- Missing rule table (DL-3): fixed, `README.md:54-60`; IDs match `packages/quish_engine/lib/src/rules/catalog.dart`.

### New findings
Major
1. `lib/features/verdict/verdict_page.dart:802` says "Always allow drops minor findings". It drops every suppressible finding, including high ones (`lists.dart` `applyUserLists`; `URL-TYPOSQUAT`, `URL-BRAND-IN-SUBDOMAIN`, `UPI-BRAND-MISMATCH`). Run: `upi://pay?pa=abc@ybl&pn=Amazon` is Caution with a high finding; after allow it is No flags. Fix the wording (also in the pictures) or the rule. Test: the text must not call these findings minor.

Minor
2. `lib/features/verdict/verdict_page.dart:337` re-analyses the already truncated `_report.input`, so `INPUT-TOO-LONG` (not suppressible) vanishes after Always allow or Always flag. Run: a 5,000-character URL is Caution, re-analysed it is No flags with no findings. Older than these commits. Test: tap Always allow on a truncated report and expect the finding to stay.
3. `lib/features/verdict/verdict_page.dart:773-792` (same pattern at 420-450): semantics dump shows two button nodes. "Add example.com to allow list" has no tap action; the tappable child says only "Always allow". Fix with one node (`excludeSemantics` plus `onTap`, or a label on the button child). Test: the labelled node has `SemanticsAction.tap`.
4. `test/features/verdict/verdict_page_test.dart:221-264`: no test taps Always allow or Always flag, so swapped or dead callbacks pass. The height check `>= 16` (line 253) proves nothing. The home line "Only minor points found" (`lib/features/home/home_page.dart:354-360`) has no test.
5. `README.md` Testing says the app has a 60% coverage gate. `.github/workflows/ci.yml:57` and `release.yml:79` run plain `flutter test`; no app gate runs. Add it or drop the claim.

Nit
6. `lib/features/history/history_page.dart` (`_verdictInfo`) shows "No warning signs" for a check that home calls "Only minor points found".
7. `README.md` picture note: github.com also appears in `docs/media/home-dark.png`, not only the redirect picture.
8. `README.md` says `tool/capture_media.sh` re-captures the screenshots; it makes only `home.png`, two verdict pictures and the GIF.
9. `docs/THREAT_MODEL.md`: "CAMERA and INTERNET only" omits the merged `ACCESS_NETWORK_STATE` (its section 6 lists it); the Drift schema is in `lib/data/db/app_database.dart`, not `lib/data/providers.dart`.

### Checked without findings
- Features list: the other lines match the code.
- All 10 PNGs show the screen their alt text names, with no personal data; the only clipping is normal scroll. The GIF (sampled frames) shows a URL verdict, home and history.
- System bar icons: readable in both themes in the pictures; no text drawn under the bars there.
- `CHANGELOG.md` and `SECURITY.md`: no mismatch found.

### Verification
- Run here, on a scratch copy: temporary tests for the semantics dump, allow-list result and re-analysis (Flutter 3.47.9, passed).
- UNVERIFIED by me: full suite, analysis, release build, emulator (coordinator's runs at c658ac0); screens with no picture for system bar contrast.

### Open for the owner
- APK size; ML Kit `datatransport` (the "nothing is sent" wording in `README.md` and the privacy screen depends on it); `ACCESS_NETWORK_STATE`.
- Physical phone check, GitHub signing secrets, release tag.

## Third look

Verdict: PASS WITH FIXES (two nits, closed below)

Reviewed bf71ee8. No blocker, major or minor is left; two nits.

### Second-look findings
1. List wording: closed, `lib/features/verdict/verdict_page.dart:798`; the pictures show the new text.
2. `INPUT-TOO-LONG` and bidi findings after a list change: closed by `QuishEngine.recheck` (`packages/quish_engine/lib/quish_engine.dart:32`).
3. One labelled, tappable node per button, both dialogs included: closed (tests and a temporary dialog check).
4. Test gaps: closed; both list buttons, the cut input and "Only minor points" are tested.
5. App coverage gate 60%: in `ci.yml` and `release.yml`.
6-9. History wording, picture note, capture script sentence and both threat model corrections: closed.

### Left to fix (nit)
- `docs/API_CONTRACTS.md` section 1.1 lists only `analyze`; add the new public `recheck`.
- `verdict_page.dart` (`_RememberSection`, "Open in browser", "Expand redirects"): the spoken label replaces the visible one and, for the list and open buttons, does not contain it ("Always allow" is read as "Add X to allow list"), so voice control by the visible words may fail (WCAG 2.5.3; not tried on a device). Start each label with the visible words.

### Verification
- Run here: `verdict_page_test.dart`, `home_page_test.dart` (14 passed), engine `lists_test.dart` (9 passed), a temporary semantics test of both dialogs (passed).
- All 10 PNGs opened, GIF frames sampled: right screens, no personal data.
- UNVERIFIED by me: full suite, coverage and emulator (commit check); the README count of 353 app tests (308 was reported at c658ac0 and this commit adds 4: compare with the test log); the new dialog labels on a device.

### Open for the owner
- ML Kit telemetry and `ACCESS_NETWORK_STATE` (the "nothing is sent" wording depends on it); APK size; U-1 to U-4 (includes phone check, signing secrets, release tag).

## After the third look

Verdict: PASS

The coordinator closed both nits in the commit that adds this text: `docs/API_CONTRACTS.md` lists `recheck`, and the spoken labels start with the visible words ("Always allow example.com"). Checked by the widget tests, the analysis and the full test suite, not by another reviewer. The README count of 353 app tests matches the test log.
