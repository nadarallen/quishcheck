# M3 App Core Review

Verdict: PASS WITH FIXES

## Findings

### Major
1. **AP-8: Privacy screen omits what turning on expansion changes** — lib/features/privacy/privacy_page.dart
   - **Scenario:** A user opens the Privacy screen to understand what data leaves the device if they enable link expansion. `PrivacyPage` covers no network by default, what is stored, where it is stored, retention, deletion, and export, but has no section explaining what turning on expansion changes.
   - **Fix:** Add a `_PrivacySection` explaining that enabling link expansion sends shortened URLs over the network to follow redirects (and any data/domain implications), while remaining off by default.
   - **Status:** fixed after the review; the fix itself was not reviewed again.

## Requirement coverage
- **IN-2**: Covered (`HomePage` paste/type form -> `CheckController.check`).
- **EN-14**: Covered (`CheckController.check` awaits `listsRepositoryProvider.watch().first` before `QuishEngine.analyze`; `VerdictPage._addToList` updates lists and re-analyzes).
- **AP-1**: Covered (`VerdictPage` shows verdict, score, `Directionality(ltr)` highlighted target/host, and severity-sorted expandable findings).
- **AP-2**: Covered (`VerdictPage._openableUri` and `UrlLauncherGuardedLauncher` restrict to `http`/`https` without userinfo; `ConfirmOpenDialog` shows full host and requires "I understand the risk" for `dangerous`; UPI/payment links are copy-only).
- **AP-3**: Covered (`VerdictPage` always renders the Copy button).
- **AP-4**: Covered (`HistoryRepository` + `HistoryPage` support list, literal substring search, detail view, single delete with undo, delete all, and pause in `SettingsPage`).
- **AP-5**: Covered (`QuishCheckApp._pruneHistoryOnStart` prunes entries older than `retentionDays` on start; default 90, 0 keeps forever).
- **AP-6**: Covered (`ListsPage` manages allow/deny lists; `VerdictPage` allows adding host/VPA to either list).
- **AP-7**: Covered (`HistoryPage._confirmAndExport` warns about raw inputs; `history_export.dart` builds contract v1 JSON; `SharePlusExporter` deletes temp file in `finally`).
- **AP-8**: Partial — missing expansion disclosure (see Major #1).
- **AP-9**: Deferred to M4 (`HomePage` has Scan QR disabled with "Scanning arrives in a later version").
- **AP-10**: Covered (`AppTheme.light`/`dark`, `Semantics` labels on actions, `ListView` + `softWrap: true`).
- **NF-1**: Covered (`test/privacy/no_network_test.dart` and `test/architecture_test.dart`).
- **SEC-2**: Covered (`AndroidManifest.xml` sets `android:allowBackup="false"`; `data_extraction_rules.xml` and `backup_rules.xml` exclude `database` and `file`).
- **SEC-3**: Covered (`rg -n "print\(|debugPrint\(" lib/` returned no matches; errors use `AppMessages.textFor(AppMessages.eDb)`).

## Missing tests
- `test/features/privacy/privacy_page_test.dart` does not assert that `PrivacyPage` explains what turning on expansion changes (AP-8).

## Unverified
- `flutter analyze --fatal-infos`, `flutter test`, `dart format --output=none --set-exit-if-changed .`, and `flutter build apk --release` could not be run in this sandbox (no Flutter/Dart toolchain).
- `git diff 38896dd..HEAD` could not be run (`.git` read-only/sandboxed); files were inspected directly.
