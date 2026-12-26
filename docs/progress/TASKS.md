# Tasks and project state: quishcheck

_Owner: coordinator. Read this first in every session. Detail goes in linked files, so keep this one short._

## Handoff
- **Last verified state (2026-12-26, implementation):** M1 and M2 merged to `main` in PR #1. M3-01 to M3-06 built on `t3/quishcheck-m3`; M3-06 tests (`no_network_test.dart`, `architecture_test.dart`, `accessibility_test.dart`) and `A-APP` / `A-APP-COV` / `A-BAN` are UNVERIFIED in this sandbox (no Flutter SDK).
- **Next action:** M3 independent `qa-reviewer` review in `docs/progress/reviews/m3-app-core.md` after coordinator runs checks. Do not start M4.
- **Deferred:** `gpay://`, `paytm://`, `bhim://`, `credpay://` deep links (m5) need a sourced contract entry first. A Cyrillic look-alike brand name in `pn` (second half of m2) is not detected. M1 carry-overs: circled-letter NFKC mapping, sourcing `upiTokens`.
- **Blockers:** none. The Flutter move to 3.47.9 happens before M3/M4 app work.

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
