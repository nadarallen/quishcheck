# Tasks and project state: quishcheck

_Owner: coordinator. Read this first in every session. Detail goes in linked files, so keep this one short._

## Handoff
- **HOLD (2026-12-17):** Antigravity quota exhausted (five-hour 0%, weekly 8%; the pool is shared with other projects). The five-hour window resets about 4 h after the failure. No retry loop. Resume only after `~/.gemini/bin/agy usage` shows capacity; the weekly pool resets 2026-12-22.
- **Last verified state:** M0 done, pushed, CI green. M1-01..03 (model/catalogue/scoring, sanitise/classify, punycode/IDNA) merged to `main`: engine format, analyze and 23 tests green locally. M1-04..10 not started.
- **Next action:** re-brief Antigravity for the remainder of M1 (M1-04..10), STOP after M1; then qa-reviewer, merge, push, CI.
- **Blockers:** Gemini quota.

## Board

| ID | Task | Owner role | Owned paths | Status | Branch / result |
|---|---|---|---|---|---|
| T-001 | Requirements and brief | coordinator (architect draft) | docs/REQUIREMENTS.md, docs/PROJECT_BRIEF.md | review | drafted 2026-12-16 |
| T-002 | Stack research and critique | researcher → critic | job repo docs/research/mobile-dotnet-project-ideas*.md | done | the critique is binding |
| T-003 | Architecture, ADRs, contracts, plan | architect | docs/ARCHITECTURE.md, docs/API_CONTRACTS.md, docs/decisions/, docs/plans/, AGENTS.md | done | ADR 0001, 0002 Accepted |
| M0 | Scaffold, workspace, tooling, CI (M0-01..04) | implementation (Antigravity) | see the plan | done | merged and pushed 984e43b, CI green |
| M1 | Engine: model, URL rules, corpus, CLI (M1-01..10) | implementation | packages/quish_engine/** | partial: M1-01..03 done, M1-04..10 todo (HOLD: quota) | — |
| M2 | Engine: UPI and payloads (M2-01..04) | implementation | packages/quish_engine/** | todo | — |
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
