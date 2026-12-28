# Android Hardening Review (M4-04)

Source: `build/m4-facts.txt` (merged release manifest and release APK) and `android/app/src/main/AndroidManifest.xml`.

## 1. Permissions

| Permission | Source | Purpose / Risk |
|---|---|---|
| `android.permission.INTERNET` | App manifest | Opt-in redirect expansion (M5, ADR 0002); no network I/O without user opt-in and dialog confirmation |
| `android.permission.CAMERA` | App manifest | QR camera scanner (SEC-4) |
| `io.github.nadarallen.quishcheck.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` | `androidx.core` | Protects non-exported dynamic broadcast receivers on Android 13+ |
| `android.permission.ACCESS_NETWORK_STATE` | `com.google.android.datatransport` / Play Services (`mobile_scanner` ML Kit) | Allows checking network connectivity; flagged in `TASKS.md` Blockers |

## 2. Exported Components

| Component | `exported` | Protecting Permission | Source / Notes |
|---|---|---|---|
| `io.github.nadarallen.quishcheck.MainActivity` | `true` | `None` | App manifest; launcher (`MAIN`) and `SEND` (`text/plain`, `image/*`) (SEC-5) |
| `androidx.profileinstaller.ProfileInstallReceiver` | `true` | `android.permission.DUMP` | `androidx.profileinstaller`; restricted to system/shell `DUMP` permission |

All other merged components (`ShareFileProvider`, `SharePlusPendingIntent`, `WebViewActivity`, `MetadataHolderService`, `MlKitComponentDiscoveryService`, `MlKitInitProvider`, `GoogleApiActivity`, `InitializationProvider`, `TransportBackendDiscovery`, `JobInfoSchedulerService`, `AlarmManagerSchedulerBroadcastReceiver`) have `exported=false`.

## 3. Telemetry Components

The merged release manifest includes ML Kit and `datatransport` components brought in by `mobile_scanner` (ML Kit barcode scanning):

- `com.google.mlkit.common.internal.MlKitComponentDiscoveryService` (`exported=false`, `permission=None`)
- `com.google.mlkit.common.internal.MlKitInitProvider` (`exported=false`, `permission=None`)
- `com.google.android.datatransport.runtime.backends.TransportBackendDiscovery` (`exported=false`, `permission=None`)
- `com.google.android.datatransport.runtime.scheduling.jobscheduling.JobInfoSchedulerService` (`exported=false`, `permission=android.permission.BIND_JOB_SERVICE`)
- `com.google.android.datatransport.runtime.scheduling.jobscheduling.AlarmManagerSchedulerBroadcastReceiver` (`exported=false`, `permission=None`)

Per M4-04 rules, these were **not** removed; a removal proposal (`tools:node="remove"`) is recorded in `docs/progress/TASKS.md` under Blockers for owner decision.

## 4. Backup Rules

`android/app/src/main/AndroidManifest.xml` sets:
- `android:allowBackup="false"`
- `android:dataExtractionRules="@xml/data_extraction_rules"`
- `android:fullBackupContent="@xml/backup_rules"`

## 5. APK Size vs NF-7 (40 MB)

- Release APK (`build/app/outputs/flutter-apk/app-release.apk`): **78,054,111 bytes** (~74.4 MiB / 78.1 MB).
- **Exceeds NF-7 (40 MB)** because the universal release APK bundles ML Kit barcode models and native libraries across ABIs.

## 6. Shared Intent Capabilities & Limits

- `MainActivity` accepts `ACTION_SEND` for `text/plain` and `image/*` only.
- Shared payloads are treated as untrusted input: they are inspected locally (or QR-decoded from a temporary image file that is discarded after decode) and never auto-open URLs, payment deep links, `tel:`, `sms:`, or `intent:` schemes, nor trigger network I/O without explicit user opt-in.

## 7. Unverified on Device

- `flutter test integration_test` on an Android emulator or physical device: **UNVERIFIED**.
- Live camera QR scanning and external app share-sheet intents on a physical device: **UNVERIFIED**.
