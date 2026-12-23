# Tasks and project state: quishcheck

_Owner: coordinator. Read this first in every session. Detail goes in linked files, so keep this one short._

## Handoff
- **Last verified state (2026-12-23, coordinator):** M1 done at fa3e96b. Re-review found one regression (the bare-email fix hid `sbi.co.in@evil.example` and `user:pass@evil.example`); the coordinator fixed it with tests. `dart analyze`, `dart format`, `dart test` (124 pass), `A-BAN` and gitleaks are clean. Coverage was 97.26% before the fix.
- **Next action:** M2. Pick these up contract-first:
  - Exact brand label on an unlisted suffix (`paytm.xyz`, `google.co.uk`) gets no brand finding under decision C. Add a separate caution-level rule for it, with its own contract entry, rather than reusing typosquat.
  - Scheme-less `127.1/a.apk` and `[::1]/a.apk` still classify as text.
  - Circled-letter NFKC mapping is still open.
  - Fill `upiTokens` from sourced data only.
- **Blockers:** none. The Flutter move to 3.47.9 happens before M3 app work.

## Board

| ID | Task | Owner role | Owned paths | Status | Branch / result |
|---|---|---|---|---|---|
| T-001 | Requirements and brief | coordinator (architect draft) | docs/REQUIREMENTS.md, docs/PROJECT_BRIEF.md | review | drafted 2026-12-16 |
| T-002 | Stack research and critique | researcher → critic | job repo docs/research/mobile-dotnet-project-ideas*.md | done | the critique is binding |
| T-003 | Architecture, ADRs, contracts, plan | architect | docs/ARCHITECTURE.md, docs/API_CONTRACTS.md, docs/decisions/, docs/plans/, AGENTS.md | done | ADR 0001, 0002 Accepted |
| M0 | Scaffold, workspace, tooling, CI (M0-01..04) | implementation (Antigravity) | see the plan | done | merged and pushed 984e43b, CI green |
| M1 | Engine: model, URL rules, corpus, CLI (M1-01..10) | implementation | packages/quish_engine/** | review | M1-01..10 done locally, 108 tests, 97.25% cov |
| M2 | Engine: UPI and payloads (M2-01..04) | implementation | packages/quish_engine/** | in progress | M2-00, M2-01 done locally |
| M3 | App core (M3-01..06) | implementation | lib/**, test/**, drift_schemas/** | todo | — |
| M4 | Inputs: scanner, share, hardening (M4-01..04) | implementation | android/**, lib/platform/**, lib/features/input/** | todo | — |
| M5 | Opt-in redirect expansion (M5-01..05) | implementation | lib/net/**, lib/features/expand/** | todo | — |
| M6 | Release, threat model, README, LEARNING (M6-01..05) | implementation | .github/**, tool/**, README.md, docs/*.md (listed) | todo | — |
| U-1..U-4 | Keystore, secrets, push and tag, the exercise rule | **user** | — | todo | see the plan "User-only tasks" |

Status values: todo · in progress · review · done · blocked · pending user approval

## Open decisions (from the plan)
- D1 licence (default MIT)
- D2 applicationId (default `io.github.nadarallen.quishcheck`)
- D3 keep expansion in v1 (default yes)
- D4 start timing (the owner's call)
- D5 the user creates the repo and pushes
- Flutter 3.47.4 → 3.47.9 (GHSA-frr6-h895-5pxp, forged TLS certs via compromised eMudhra CAs): owner approved "if necessary" (2026-12-23). Not needed for M1–M2 (engine has no network code). Upgrade locally, in `ci.yml`, the plan and AGENTS.md §5 before M4/M5 (app TLS, release APK).

## Done

| ID | Task | Result |
|---|---|---|
