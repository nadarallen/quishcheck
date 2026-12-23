# Tasks and project state: quishcheck

_Owner: coordinator. Read this first in every session. Detail goes in linked files, so keep this one short._

## Handoff
- **Last verified state (2026-12-23, implementation):** M2-00..04 done on `t3/quishcheck-m1` (`quish_engine` v1.0.0). `dart format`, `dart analyze --fatal-infos`, `dart test` (168/168 pass; 168 golden corpus cases: 115 URL, 32 UPI, 21 payloads; 20k fuzz; bench p95 1.052 ms), `A-ENG-COV` (97.65%, min 90), and `A-BAN` (`banned_apis.sh`) all pass.
- **Next action:** M2 exit gate: coordinator review of the UPI explanations (tone, accuracy). Open M1 carry-overs still unaddressed in M2: circled-letter NFKC mapping, and sourcing `upiTokens` if desired.
- **Blockers:** none. The Flutter move to 3.47.9 happens before M3/M4 app work.

## Board

| ID | Task | Owner role | Owned paths | Status | Branch / result |
|---|---|---|---|---|---|
| T-001 | Requirements and brief | coordinator (architect draft) | docs/REQUIREMENTS.md, docs/PROJECT_BRIEF.md | review | drafted 2026-12-16 |
| T-002 | Stack research and critique | researcher → critic | job repo docs/research/mobile-dotnet-project-ideas*.md | done | the critique is binding |
| T-003 | Architecture, ADRs, contracts, plan | architect | docs/ARCHITECTURE.md, docs/API_CONTRACTS.md, docs/decisions/, docs/plans/, AGENTS.md | done | ADR 0001, 0002 Accepted |
| M0 | Scaffold, workspace, tooling, CI (M0-01..04) | implementation (Antigravity) | see the plan | done | merged and pushed 984e43b, CI green |
| M1 | Engine: model, URL rules, corpus, CLI (M1-01..10) | implementation | packages/quish_engine/** | review | M1-01..10 done locally, 108 tests, 97.25% cov |
| M2 | Engine: UPI and payloads (M2-01..04) | implementation | packages/quish_engine/** | review | M2-00..04 done locally, 168 tests, 97.65% cov, v1.0.0 |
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
