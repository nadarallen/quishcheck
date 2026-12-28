# Tasks and project state: quishcheck

_Owner: coordinator. Read this first in every session. Detail goes in linked files, so keep this one short._

## Handoff
- **Last verified state (2026-12-28, implementation):** M1 and M2 merged to `main` in PR #1. M3-01 to M3-06 built on `t3/quishcheck-m3`; toolchain moved from Flutter 3.47.4 to 3.47.9 (Dart 3.13.7) on this branch. M5-05 hardening pass completed (`lib/net/address_policy.dart`, `test/net/ssrf_matrix_test.dart`, `docs/research/expansion-review-m5.md`); `A-ALL` is UNVERIFIED in this sandbox (no Flutter SDK).
- **Next action:** QA security review in `docs/progress/reviews/m5-expansion.md` (M5 exit gate), then M4 (inputs).
- **Deferred:** `gpay://`, `paytm://`, `bhim://`, `credpay://` deep links (m5) need a sourced contract entry first. A Cyrillic look-alike brand name in `pn` (second half of m2) is not detected. M1 carry-overs: circled-letter NFKC mapping, sourcing `upiTokens`.
- **Blockers:** none.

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
| M5 | Opt-in redirect expansion (M5-01..05) | implementation | lib/net/**, lib/features/expand/** | review | M5-05 hardening pass done |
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
