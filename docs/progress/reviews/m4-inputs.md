# M4 Independent Review: Scanner, Share Intake & Hardening

Verdict: PASS WITH FIXES

## Summary
Traced `android/app/src/`, `lib/platform/`, `lib/features/input/`, `lib/main.dart`, `lib/app/router.dart`, and their unit/widget tests against `docs/API_CONTRACTS.md` §2 and `docs/research/android-hardening-m4.md`. Hostile-intent handling, 10 MB streaming cap, cache-path canonicalization, lifecycle/race guards, and QR preview sanitization are solid. Two pre-existing release-build findings from `docs/research/android-hardening-m4.md` remain open.

## Findings

### Minor

1. **NF-7: Universal release APK exceeds 40 MB**
   - Location: `docs/research/android-hardening-m4.md:45-48`
   - Scenario: The universal release APK (`78,054,111` bytes / ~78.1 MB) exceeds the 40 MB target because `mobile_scanner` bundles ML Kit barcode models and native libraries across all ABIs.
   - Smallest fix: Split APKs by ABI (`--split-per-abi`) for release distribution or document the ML Kit universal-APK exception in `NF-7`.

2. **NF-10 / SEC-4: Merged manifest includes ML Kit `datatransport` and `ACCESS_NETWORK_STATE`**
   - Location: `docs/research/android-hardening-m4.md:12,26-34`
   - Scenario: `mobile_scanner` pulls in `com.google.android.datatransport` (`TransportBackendDiscovery`, `JobInfoSchedulerService`, `AlarmManagerSchedulerBroadcastReceiver`) and `android.permission.ACCESS_NETWORK_STATE`.
   - Smallest fix: Apply the owner-approved `tools:node="remove"` manifest rules if ML Kit telemetry transport is not required.

## Checklist Verification (Code-Traced)
- **Hostile intents & extra types** (`android/app/src/main/kotlin/io/github/nadarallen/quishcheck/MainActivity.kt:129-156`): `getStreamUri` and `extractTextShare` catch `Throwable`, returning `unreadable` without crashing. `ShareIntentHandler.isAllowedShareUri` (`ShareIntentHandler.kt:64-85`) rejects `file://`, blank authorities, and own/user-prefixed/dotted own authorities.
- **10 MB cap & cache cleanup** (`ShareIntentHandler.kt:132-199`): `ShareCache.copyToCache` counts streamed bytes rather than trusting provider metadata, deletes partial files on overflow (`> 10 MB`) or exception, and runs on `ioExecutor` (`MainActivity.kt:106`). `ShareCache.discardFile` canonicalizes paths to block `../` and symlinks; `deleteStaleFiles` removes >1 h files on startup.
- **Lifecycle, races & double navigation** (`MainActivity.kt:27-39`, `ShareInbox` in `ShareIntentHandler.kt:205-239`, `lib/features/input/share/share_listener.dart:43-95`, `lib/features/input/scan/scan_page.dart:51-73,174-205`): `MainActivity` ignores `savedInstanceState != null` and `FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY`, uses `shareGeneration` to discard stale async copies, and `ShareInbox` buffers initial/stream shares until Dart listens. `ScanPage` stops the camera on pause/inactive and sets `_handlingDetection = true` before navigation.
- **Picker & logging** (`lib/features/input/picker/qr_picker_page.dart:7-24`, `MainActivity.kt`): `sanitizeQrPreviewText` strips ASCII controls and Unicode bidi overrides; Kotlin never logs extras; `lib/` has no `print`/`debugPrint` or auto-opened links.

## Unverified
- `flutter analyze --fatal-infos`, `flutter test`, `dart format`, and `./gradlew test` (Flutter, Gradle, and Android SDK are unavailable in this sandbox).
- `flutter test integration_test` and live camera / share-sheet intents on a physical Android device or emulator.
