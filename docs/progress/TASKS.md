# Tasks and project state: quishcheck

_Owner: coordinator. Read this first in every session. Detail goes in linked files, so keep this one short._

## Handoff
- **Last verified state (2026-12-29):** M0–M5 are built and reviewed. M6 (M6-01..05) is built on `t3/quishcheck-m3`. `pubspec.yaml` is `1.0.0+1`, `CHANGELOG.md` is written. **Emulator media (M6-03):** screenshots and `demo.gif` in `docs/media/` captured on Android 14 (API 34) x86_64 emulator. **UNVERIFIED:** physical phone run (camera, first permission prompt, real share sheet, TalkBack), GitHub CI, and release workflow.
- **Next action:** M6 exit gate (`qa-reviewer` review in `docs/progress/reviews/m6-release.md`), then owner steps U-1 to U-4 and the two open decisions below.
- **Open decisions (owner):**
  - **M4-04 telemetry (NF-10):** merged release manifest includes `ACCESS_NETWORK_STATE` and `com.google.android.datatransport` / ML Kit components from `mobile_scanner`. Proposed fix: `tools:node="remove"` for `ACCESS_NETWORK_STATE` and the three `datatransport` components in `AndroidManifest.xml`, then verify on device.
  - **APK size (NF-7):** universal release APK is 78.1 MB vs 40 MB target. Options: `--split-per-abi` or record an exception to NF-7.
- **Deferred:** `gpay://`, `paytm://`, `bhim://`, `credpay://` deep links (need sourced contract entry); Cyrillic look-alike brand name in `pn`; circled-letter NFKC mapping; sourcing `upiTokens`.

## Requirements before 1.0.0
- **M-priority met:** IN-2, IN-6, EN-1..EN-10, EN-12..EN-15, AP-1..AP-4, AP-6, AP-8, EX-1..EX-5, SEC-2..SEC-9, DL-3..DL-5.
- **Not met, partly met, or unverified:**
  - IN-1, IN-3, AP-9, AP-10: implemented and tested in widget/emulator tests; physical phone (camera, first permission prompt, real share sheet, TalkBack) is **UNVERIFIED** (owner).
  - SEC-1, DL-1, DL-2: workflows and `.gitignore` are in place; GitHub secrets, CI run, and `v*` tag release are **UNVERIFIED** until owner runs U-1..U-3.
  - NF-7 (APK size): 78.1 MB vs 40 MB target — **open** (owner decides `--split-per-abi` or exception).
  - NF-10 (no telemetry): ML Kit `datatransport` / `ACCESS_NETWORK_STATE` in merged manifest — **open** (owner decides whether to strip).

## Board

| ID | Task | Owner role | Owned paths | Status | Branch / result |
|---|---|---|---|---|---|
| T-001..T-003 | Requirements, research, architecture | coordinator / architect | docs/ | done | ADR 0001, 0002 Accepted |
| M0 | Scaffold, workspace, tooling, CI (M0-01..04) | implementation | see plan | done | merged `984e43b`, CI green |
| M1–M2 | Engine: model, URL/UPI/payload rules, CLI | implementation | packages/quish_engine/** | done | merged to `main` (PR #1) |
| M3 | App core (M3-01..06) | implementation | lib/**, test/**, drift_schemas/** | done | built on `t3/quishcheck-m3` |
| M4 | Inputs: scanner, share, hardening (M4-01..04) | implementation | android/**, lib/platform/**, lib/features/input/** | done | PASS WITH FIXES (2 owner decisions open) |
| M5 | Opt-in redirect expansion (M5-01..05) | implementation | lib/net/**, lib/features/expand/** | done | security review PASS |
| M6 | Release, threat model, README, LEARNING (M6-01..05) | implementation | .github/**, tool/**, README.md, docs/*.md | review | built; awaiting `m6-release.md` review |
| U-1..U-4 | Keystore, secrets, push and tag, exercise rule | **user** | — | todo | see plan "User-only tasks" |

Status values: todo · in progress · review · done · blocked · pending user approval

## Open decisions (from the plan)
- D1 licence (MIT) · D2 applicationId (`io.github.nadarallen.quishcheck`) · D3 keep expansion in v1 (yes) · D4 start timing (owner) · D5 repo/push (owner)
