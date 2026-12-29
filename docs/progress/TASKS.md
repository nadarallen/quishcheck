# Tasks and project state: quishcheck

_Owner: coordinator. Read this first in every session. Detail goes in linked files, so keep this one short._

## Handoff
- **Last verified state (2026-12-29, at `268e750`):** M1 and M2 are on `main` (PR #1). M3, M5 and M4 are built on `t3/quishcheck-m3`; M3 and M5 are pushed up to `454a3e7`, M4 is local only. Flutter 3.47.9 (Dart 3.13.7). The analyzer and the banned-API script pass, with 308 app tests and 19 Android unit tests; the release APK builds (78.1 MB). M4 review `docs/progress/reviews/m4-inputs.md`: PASS WITH FIXES, two minor findings, both owner decisions listed under Blockers. **Emulator media (M6-03):** screenshots and `demo.gif` in `docs/media/` were captured by the coordinator on an Android 14 (API 34) x86_64 emulator (`build/m6-emulator.txt`: cold start, shared link `Dangerous` verdict, shared UPI verdict, history list, and live `http://github.com/` redirect expansion with no crash). **UNVERIFIED:** a run on a physical phone (camera, first camera permission prompt, real share sheet), GitHub CI, the `emulator` CI job.
- **Next action:** the owner's check on a phone, then M6.
- **For M6:** the README says redirects use HEAD only; the app falls back to `GET` with `Range: bytes=0-0` on 405 and 501. The residual risks for the threat model are in `docs/research/expansion-review-m5.md`; add that response headers have no size limit of their own (the time limit bounds them).
- **Deferred:** `gpay://`, `paytm://`, `bhim://`, `credpay://` deep links (m5) need a sourced contract entry first. A Cyrillic look-alike brand name in `pn` (second half of m2) is not detected. M1 carry-overs: circled-letter NFKC mapping, sourcing `upiTokens`.
- **Blockers:** M4-04 telemetry question (owner decision): the merged release manifest (`build/m4-facts.txt`) includes `android.permission.ACCESS_NETWORK_STATE` and `com.google.android.datatransport` / ML Kit components (`TransportBackendDiscovery`, `JobInfoSchedulerService`, `AlarmManagerSchedulerBroadcastReceiver`, `MlKitComponentDiscoveryService`, `MlKitInitProvider`) from `mobile_scanner`. `datatransport` may send ML Kit usage/telemetry events when network is available. Proposed fix: add `tools:node="remove"` for `ACCESS_NETWORK_STATE` and the three `datatransport` components in `AndroidManifest.xml` (keeping `MlKitInitProvider` and `MlKitComponentDiscoveryService` so ML Kit barcode initialization does not break). Removing `datatransport` may cause ML Kit's internal telemetry logger to no-op or log a warning; needs device verification.
- **APK size question (owner decision):** the universal release APK is 78.1 MB and NF-7 asks for 40 MB. Options: ship one APK per ABI (`--split-per-abi`), or record an exception to NF-7.

- **M2 re-review follow-ups (2026-12-23, coordinator):** short brand tokens must stand alone in a VPA, so `sbicard@sbi` or `jiomart@ybl` can still raise UPI-BRAND-MISMATCH. That false alarm is accepted (a prefix match would also accept `licence` for LIC). The fix is sourced `upiTokens`. The Cyrillic look-alike in `pn`, `10/month`-style URLs and `gpay://`/`paytm://` schemes are deferred.

## Board

| ID | Task | Owner role | Owned paths | Status | Branch / result |
|---|---|---|---|---|---|
| T-001 | Requirements and brief | coordinator (architect draft) | docs/REQUIREMENTS.md, docs/PROJECT_BRIEF.md | review | drafted 2026-12-16 |
| T-002 | Stack research and critique | researcher → critic | job repo docs/research/mobile-dotnet-project-ideas*.md | done | the critique is binding |
| T-003 | Architecture, ADRs, contracts, plan | architect | docs/ARCHITECTURE.md, docs/API_CONTRACTS.md, docs/decisions/, docs/plans/, AGENTS.md | done | ADR 0001, 0002 Accepted |
| M0 | Scaffold, workspace, tooling, CI (M0-01..04) | implementation (Antigravity) | see the plan | done | merged and pushed 984e43b, CI green |
| M1 | Engine: model, URL rules, corpus, CLI (M1-01..10) | implementation | packages/quish_engine/** | done | merged to main in PR #1 |
| M2 | Engine: UPI and payloads (M2-01..04) | implementation | packages/quish_engine/** | done | merged to main in PR #1 |
| M3 | App core (M3-01..06) | implementation | lib/**, test/**, drift_schemas/** | review | M3-01..06 built on `t3/quishcheck-m3` |
| M4 | Inputs: scanner, share, hardening (M4-01..04) | implementation | android/**, lib/platform/**, lib/features/input/** | done | M4-01..04 on `t3/quishcheck-m3`, review PASS WITH FIXES (two owner decisions open) |
| M5 | Opt-in redirect expansion (M5-01..05) | implementation | lib/net/**, lib/features/expand/** | done | M5-01..05 on `t3/quishcheck-m3`, security review PASS |
| M6 | Release, threat model, README, LEARNING (M6-01..05) | implementation | .github/**, tool/**, README.md, docs/*.md (listed) | todo | — |
| U-1..U-4 | Keystore, secrets, push and tag, the exercise rule | **user** | — | todo | see the plan "User-only tasks" |

Status values: todo · in progress · review · done · blocked · pending user approval

## Open decisions (from the plan)
- D1 licence (default MIT)
- D2 applicationId (default `io.github.nadarallen.quishcheck`)
- D3 keep expansion in v1 (default yes)
- D4 start timing (the owner's call)
- D5 the user creates the repo and pushes

## Done

| ID | Task | Result |
|---|---|---|
