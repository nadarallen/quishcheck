# Threat Model (STRIDE-lite)

## 1. What is protected
- **User's device, credentials, and funds**: against phishing URLs, look-alike domains, malicious QR payloads, and prefilled UPI payment scams.
- **User's privacy**: offline-first design with no analytics, no automatic network requests, no cloud backup of scan history, and no logging of raw user inputs.
- **Local network and device services**: against SSRF and DNS rebinding when optional redirect expansion is enabled.
- **Release integrity**: signing key custody and pinned CI/CD supply chain.

## 2. Who attacks
- **Phishers and scammers**: distributing malicious QR codes, shortened links, or UPI payment links via posters, messaging apps, or share sheets.
- **Malicious web servers and redirectors**: attempting SSRF, DNS rebinding, slowloris/timeout exhaustion, or non-HTTP scheme redirects during optional expansion.
- **Supply-chain or build-pipeline attackers**: targeting GitHub Actions workflows or release signing keys.

## 3. Trust boundaries

```mermaid
flowchart LR
  Input["Untrusted Input (Camera QR, Share Sheet, Paste)"] --> Platform["App UI & Platform (share_channel, qr_decoder)"]
  Platform --> Engine["Pure Offline Engine (packages/quish_engine)"]
  Engine --> Storage["Local Storage (Drift SQLite, no cloud backup)"]
  Platform -. "Opt-in + ConfirmExpandDialog + ConsentToken" .-> Expand["Expansion Service (lib/features/expand)"]
  Expand --> Net["SafeNetClient & AddressPolicy (lib/net)"]
  Net --> Internet["Public Internet (http/https 80/443 only)"]
  Repo["Source Repo"] --> CI["Release Workflow (.github/workflows/release.yml)"]
  CI --> Artifact["Signed APK + SHA-256 Checksum"]
```

## 4. STRIDE-lite tables

### Engine input (`packages/quish_engine`)

| Threat | What stops it (file & test) | What is left |
|---|---|---|
| **Spoofing**: IDN homographs, Unicode confusables, and look-alike brand domains | Skeleton & IDNA normalization against bundled confusables and brand list (`packages/quish_engine/test/rules/url_brand_rules_test.dart`, `packages/quish_engine/test/idna/idna_test.dart`) | Cyrillic look-alike brand names in a UPI payee name are not detected |
| **Tampering**: Malformed URLs, oversized strings, or control characters | Input sanitization and bounded parsing (`packages/quish_engine/test/pipeline/sanitize_test.dart`, `packages/quish_engine/test/fuzz_test.dart`) | — |
| **Information Disclosure**: Engine making network or filesystem calls | Pure Dart package with zero runtime dependencies (`packages/quish_engine/test/purity_test.dart`) | — |
| **Denial of Service**: Algorithmic complexity or ReDoS on crafted inputs | Bounded sanitization and non-backtracking checks (`packages/quish_engine/test/bench_test.dart`) | — |
| **Elevation of Privilege**: Dangerous schemes (`javascript:`, `intent:`, `tel:`, `sms:`) | Flagged by payload rules (`packages/quish_engine/test/rules/payload_rules_test.dart`); never auto-launched | `gpay://` and similar payment app schemes are not recognised |

### Share channel & QR input (`lib/platform/`, `android/app/src/main/AndroidManifest.xml`)

| Threat | What stops it (file & test) | What is left |
|---|---|---|
| **Spoofing**: Intent hijacking or becoming a default browser | `MainActivity` only accepts `MAIN/LAUNCHER` and `SEND` (`text/plain`, `image/*`); no `VIEW` filter for `http`/`https` (`android/app/src/main/AndroidManifest.xml`) | Live device share-sheet intents are **UNVERIFIED** on physical device/emulator |
| **Tampering**: Oversized or malformed shared images | Shared images are copied to app cache, capped at 10 MB, and deleted after decode (`lib/platform/qr_decoder.dart`) | Live camera & image decode on device are **UNVERIFIED** |
| **Information Disclosure**: Broad storage access or logging raw inputs | No storage permissions (only `CAMERA`, `INTERNET` and, through ML Kit, `ACCESS_NETWORK_STATE`); `print` and `debugPrint` are banned in `lib/` | — |
| **Elevation of Privilege**: Auto-opening scanned or shared links | `lib/platform/guarded_launcher.dart` blocks `upi:`, `tel:`, `sms:`, and `intent:` schemes (copy-only) | — |

### Local storage (`lib/data/`, `android/app/src/main/res/xml/`)

| Threat | What stops it (file & test) | What is left |
|---|---|---|
| **Information Disclosure**: Scan history leaked to cloud backup | `android:allowBackup="false"`, `android/app/src/main/res/xml/backup_rules.xml`, and `android/app/src/main/res/xml/data_extraction_rules.xml` exclude the database | Local SQLite database is not encrypted at rest on a rooted/compromised device |
| **Information Disclosure**: Raw URLs or VPAs written to logs | `print` and `debugPrint` banned in `lib/`; errors carry rule IDs only | — |
| **Tampering**: History corruption or invalid state | Typed Drift schema (`lib/data/db/app_database.dart`) verified by `test/features/history/history_page_test.dart` | — |

### Expansion (`lib/features/expand/`, `lib/net/`)

| Threat | What stops it (file & test) | What is left |
|---|---|---|
| **Spoofing**: DNS rebinding between lookup and connect | Every hop resolves via `AddressResolver.lookup`, rejects if any IP is blocked, and pins `addresses.first` in `lib/net/safe_http_transport.dart` (`test/net/ssrf_matrix_test.dart`, `test/net/safe_http_transport_test.dart`) | OS-level DNS answers (`lib/net/resolver.dart`) are trusted; no fallback to second IP on dual-stack failure |
| **Tampering**: SSRF to private, loopback, link-local, or wrapped IPv6 ranges | `lib/net/address_policy.dart` blocks all reserved/private IPv4, IPv6, scoped `%`, and wrapped IPv4-in-IPv6 (`::ffff:0:0/96`, `64:ff9b::/96`, `2002::/16`) (`test/net/address_policy_test.dart`, `test/net/ssrf_matrix_test.dart`) | — |
| **Information Disclosure**: Unintended network requests or exception leaks | Off by default; requires `ConfirmExpandDialog` and single-use 60 s `ConsentToken` (`test/features/expand/expansion_service_test.dart`, `test/features/expand/expansion_ui_test.dart`). Raw exceptions are never leaked (`test/net/ssrf_matrix_test.dart`) | Reveals user's IP address and `quishcheck/<version>` User-Agent to target servers when opted in |
| **Denial of Service**: Redirect loops, slowloris, or large bodies | Max 5 redirects (6 requests), 4 s connect, 5 s per hop, 15 s total, `http`/`https` ports 80/443 only, body never read (`test/features/expand/expansion_service_test.dart`) | Response headers have no size limit of their own; the time limit bounds them |
| **Elevation of Privilege**: Redirects to non-HTTP schemes | Non-http(s) `Location` stops the chain (`StopReason.nonHttpLocation`) and is never followed | — |

### Release supply chain (`.github/workflows/`)

| Threat | What stops it (file & test) | What is left |
|---|---|---|
| **Tampering**: Compromised third-party GitHub Actions | All actions in `.github/workflows/ci.yml` and `.github/workflows/release.yml` are pinned by full commit SHA | — |
| **Elevation of Privilege**: Over-privileged workflow tokens | Workflow `permissions` default to `contents: read`; only the release job gets `contents: write` (`.github/workflows/release.yml`) | — |
| **Information Disclosure**: Signing key or password leak | Release keystore and passwords live only in GitHub Actions secrets; `key.properties`, `*.jks`, and `*.keystore` are gitignored | — |
| **Tampering**: Modified release APK | Every release publishes a SHA-256 checksum alongside the signed APK | Users sideloading must manually verify the checksum and signing certificate |

## 5. Residual risks
- **Attacker-controlled public endpoints**: Expansion reveals the user's IP address and `quishcheck/<version>` User-Agent to the target server and any redirectors in the chain (mitigated by opt-in setting and per-run `ConfirmExpandDialog`).
- **Dual-stack / multi-A-record timing**: If a domain returns multiple public IPs and the first is unreachable, `SafeNetClient` does not fall back to the second IP to prevent fallback to an unpinned address.
- **Response header size**: Response headers in expansion have no size limit of their own; the per-hop (5 s) and total (15 s) time limits bound them.
- **HTTP method fallback**: `HEAD` falls back to `GET` with `Range: bytes=0-0` on `405` and `501`.
- **OS-level DNS**: DNS answers of the device are trusted; if the local resolver is compromised, public-looking responses could be spoofed, though private/reserved IPs are still blocked by `AddressPolicy`.
- **UPI payee look-alikes**: A Cyrillic look-alike brand name in a UPI payee name is not detected.
- **Payment app schemes**: `gpay://` and similar schemes are not recognised.
- **Verdict scope**: A clean verdict is not a promise that a link is safe.

## 6. ML Kit telemetry finding (M4-04)
- The merged release manifest includes ML Kit and `datatransport` components brought in by `mobile_scanner`:
  - `com.google.mlkit.common.internal.MlKitComponentDiscoveryService`
  - `com.google.mlkit.common.internal.MlKitInitProvider`
  - `com.google.android.datatransport.runtime.backends.TransportBackendDiscovery`
  - `com.google.android.datatransport.runtime.scheduling.jobscheduling.JobInfoSchedulerService`
  - `com.google.android.datatransport.runtime.scheduling.jobscheduling.AlarmManagerSchedulerBroadcastReceiver`
  - `android.permission.ACCESS_NETWORK_STATE`
- These components may send usage data to Google (not observed, not tested).
- This stands against NF-10 (no telemetry, no analytics SDK, no crash reporter).
- The owner's decision on whether to remove them is open.
