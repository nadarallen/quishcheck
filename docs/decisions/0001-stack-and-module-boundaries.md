# 0001: Stack and module boundaries (pure-Dart engine package, Riverpod, Drift, hand-written share channel)

- **Status:** Proposed
- **Date:** 2026-12-16
- **Deciders:** the user (approval), the coordinator, the architect
- **Requirements:** IN-1..IN-4, EN-1..EN-16, AP-4, NF-1..NF-6, SEC-3..SEC-5
- **Evidence:**
  - `job-agent repo (private, local): docs/research/mobile-dotnet-project-ideas.md` §3.2
  - the `-critique.md` §4–§5
  - a scratch `flutter create` and `pub add` on Flutter 3.47.4 (2026-12-16) resolved every allowlisted package

## Context
quishcheck has to be offline, explainable and heavily unit-tested, and it has to be defensible in interviews. The engine is the product, and the UI is a thin shell around it. Four choices force a decision now, because they shape the repo layout and the allowlist:
1. where the engine lives
2. state management
3. persistence
4. how to receive Android shares

## Options considered

### A. Where the engine lives

| Option | Security | Cost | Complexity | Scalability | Maintainability | Effort |
|---|---|---|---|---|---|---|
| A1 Separate pure-Dart package `packages/quish_engine` (pub workspace) | 5: a purity test proves there's no I/O in the engine | 5: free | 4: one extra pubspec | 5: reusable by a CLI or a server later | 5: hard boundary, runs under `dart test` in seconds | 4: about half a day of setup |
| A2 Folder `lib/engine/` in the app | 3: the boundary is only a convention | 5 | 5 | 3 | 3: Flutter imports creep in | 5 |

- A1: the boundary is machine-checked, its tests are fast, and the CLI comes free. It is also a better interview story.
- A2: simplest, but tests need the Flutter test runner and the purity rule can't be enforced cheaply.

### B. State management

| Option | Security | Cost | Complexity | Scalability | Maintainability | Effort |
|---|---|---|---|---|---|---|
| B1 Riverpod 3, no codegen | 4: neutral | 5 | 3: has a learning curve | 4 | 4: provider overrides make fakes trivial | 4 |
| B2 provider + ChangeNotifier | 4 | 5 | 4: already known from meetingroombookingsys | 3 | 3: overrides are clumsier | 5 |
| B3 Plain `setState` + InheritedWidget | 4 | 5 | 5 | 2 | 2: DI and testing need hand-rolled seams | 4 |

- B1: overriding the DB, scanner, channel and transport in tests is the main need. It also adds a second state library to the user's portfolio.
- B2: familiar, but it repeats meetingroombookingsys and adds no new evidence.
- B3: too little structure for history, settings and expansion state.

### C. Persistence

| Option | Security | Cost | Complexity | Scalability | Maintainability | Effort |
|---|---|---|---|---|---|---|
| C1 Drift (+ drift_flutter) | 5: parameterised by construction | 5 | 3: needs codegen | 5: typed queries, migrations, schema tests | 5 | 3 |
| C2 sqflite with raw SQL | 4: easy to hand-roll string SQL | 5 | 4 | 3 | 3: no migration testing | 4 |
| C3 shared_preferences JSON blob | 3 | 5 | 5 | 1: no search or retention queries | 2 | 5 |

- C1: the brief names Drift. It brings typed queries, generated migration tests, and a common hiring ask.
- C2: the critique's lighter pick, but it gives weaker evidence and has no generated migration tests.
- C3: can't search or prune efficiently.

### D. Share-sheet intake

| Option | Security | Cost | Complexity | Scalability | Maintainability | Effort |
|---|---|---|---|---|---|---|
| D1 Hand-written Kotlin intent handler + MethodChannel/EventChannel | 5: we own the caps, the MIME filter and the cache cleanup | 5 | 3: about 120 lines of Kotlin | 4 | 4: small, JVM unit-tested | 3 |
| D2 `receive_sharing_intent` plugin | 3: copies files with a broad scope, and our caps aren't applied | 5 | 4 | 4 | 2: maintenance has been intermittent (UNVERIFIED on 2026-12-16) | 4 |

- D1: shows platform-channel skill, has no third-party dependency, and enforces SEC-4 and SEC-5.
- D2: less code, but an outside package on the trust boundary.

## Decision
- **A1:** a pub workspace with `packages/quish_engine` (zero runtime deps, purity test).
- **B1:** Riverpod 3 without codegen.
- **C1:** Drift with drift_flutter. Do not add `sqlite3_flutter_libs`, which resolved as `0.6.0+eol`.
- **D1:** a hand-written share channel (contract in `docs/API_CONTRACTS.md` §2).
- **go_router** for navigation.
- **mobile_scanner 7** (with ML Kit bundled, so it works offline) behind a `QrDecoder` interface.

## When to pick otherwise
- **B2** if the user wants the two Flutter repos to share one pattern for interview simplicity.
- **C2** if the Drift codegen slows Antigravity down by more than a day in M3.
- **D2** if the Kotlin JVM unit tests can't run in CI (M4-02 spike fails).

## Consequences
- **Positive:**
  - The engine is provably I/O-free and portable (CLI today, server later).
  - Every platform dependency is behind a fakeable interface.
  - CI is fast.
- **Negative / accepted risks:**
  - The codegen step means generated files must be committed and CI must check them for drift.
  - Riverpod 3's API is newer than most tutorials, so Antigravity must follow the official docs and not Riverpod 2 examples.
  - ML Kit is a closed Google binary, and whether it sends telemetry is UNVERIFIED (task M4-04).
- **Follow-up tasks:** M0-02 (workspace), M1-* (engine), M3-02 (Drift), M4-01/02 (scanner and channel).

## Rejected alternatives
- Native Kotlin app: a third stack, and it can't show the shared Dart engine.
- Firebase or any backend: violates offline-by-default and adds telemetry.
