# AGENTS.md: quishcheck (instructions for coding agents, mainly Google Antigravity)

Category: **Flutter** · Path: `~/Projects/Flutter/quishcheck` · Created: 2026-12-16

This project follows the global delegation-first workflow in `~/.claude/CLAUDE.md`. Claude owns planning, architecture and review. **Antigravity writes all code and unit tests.** The plan is binding. If you think it is wrong, stop and write the question into `docs/progress/TASKS.md` (Handoff → Blockers) instead of improvising.

## 1. Read first, in this order
1. `docs/progress/TASKS.md`: current state, blockers and open decisions
2. `docs/plans/IMPLEMENTATION_PLAN.md`: the ordered task list, which is your work queue
3. `docs/ARCHITECTURE.md` and `docs/API_CONTRACTS.md`: module boundaries and exact interfaces
4. `docs/REQUIREMENTS.md`: stable IDs. Never drop or renumber one.
5. `docs/decisions/0001-*.md` and `docs/decisions/0002-*.md`
6. The existing code, before you change it

## 2. How to work
- Go **one milestone at a time (M0 → M6), task by task, in the plan's order.**
- **STOP at the end of the milestone you were briefed for. Do not start the next milestone, and do not push.**
- For every task:
  1. Write the unit tests named in the task (tests first where practical), then the code.
  2. Run the task's acceptance commands (defined at the top of the plan: `A-ENG`, `A-APP`, `A-APK`, and so on). The base checks are:
     - `flutter analyze --fatal-infos`
     - `flutter test`
     - `dart format --output=none --set-exit-if-changed .`
     - `flutter build apk --release`
     - `cd packages/quish_engine && dart test`
  3. Only when they pass and the task's definition of done holds, tick its checkbox `[x]` in the plan and update the board in `docs/progress/TASKS.md`.
  4. Make **one commit per task**: `type(scope): <TASK-ID> <summary>`. **Never push**, and never create remote repositories, tags or releases.
- Every change ships with tests. A change without tests is not done. Never delete, skip or weaken an existing test to make the suite pass. The one exception is the planned `skip:` in M6-04.
- Don't mark anything done that you didn't run. Write **UNVERIFIED** for anything you couldn't run (no device, no emulator, a Gradle daemon killed for lack of memory, CI not pushed).
- Open decisions D1–D5 belong to the user. Implement the documented default, and never pick another option yourself.
- Contract changes (`docs/API_CONTRACTS.md`) come first, in their own commit, and are flagged to the coordinator.

## 3. Hard rules (never break these)
- **No secrets in the repo.** That covers keystores, `key.properties`, passwords and tokens. Release signing uses the GitHub Actions secrets `QC_KEYSTORE_BASE64`, `QC_KEYSTORE_PASSWORD`, `QC_KEY_ALIAS` and `QC_KEY_PASSWORD`, which the user sets (U-2). A throwaway test keystore may exist only in `$TMPDIR` and is never committed. The only exception is the self-signed TLS **test fixture** for M5 (CN=`pin.test`), which must be labelled as such.
- **Offline by default.** No network I/O unless the user enabled expansion **and** confirmed the dialog (ADR 0002). Network code lives only in `lib/net/`. Tests never touch the internet; M5 uses loopback servers only.
- **Never open a link or launch a payment app automatically.** UPI, payment deep links, `tel:`, `sms:` and `intent:` are copy-only.
- **No live malicious URLs** in the repo, tests or docs. Use synthetic hosts.
- **Never log user input** (URLs, VPAs, text). `print` and `debugPrint` are banned in `lib/`.
- **Free tier only.** No paid services and no API keys. No Play Store.
- Bundled data must be factual and sourced (`packages/quish_engine/data/SOURCES.md`). Never invent a brand's official domain or a UPI handle.
- Do not implement the user's exercise rule (`URL-HYPHEN-HEAVY`, M6-04).
- Do not edit `docs/decisions/**`, `docs/ARCHITECTURE.md`, `docs/API_CONTRACTS.md` (except contract-first changes that the coordinator asked for), `docs/REQUIREMENTS.md` or `docs/PROJECT_BRIEF.md`.

## 4. Dependency allowlist (anything else needs an ADR and the user's approval)

| Package | Constraint | Where |
|---|---|---|
| flutter_riverpod | ^3.5.0 | app |
| go_router | ^18.2.1 | app |
| drift | ^2.36.0 | app |
| drift_flutter | ^0.3.1 | app |
| path_provider | ^2.1.6 | app |
| mobile_scanner | ^7.5.1 | app |
| url_launcher | ^6.3.3 | app |
| share_plus | ^13.3.1 | app |
| quish_engine | path (workspace) | app |
| flutter_lints | ^6.0.0 | app dev |
| drift_dev | ^2.36.0 | app dev |
| build_runner | ^2.16.1 (2.16.2+ needs analyzer 14, incompatible with Flutter's pinned test) | app dev |
| mocktail | ^1.0.5 | app dev |
| flutter_test, integration_test | sdk | app dev |
| test, lints, coverage | latest compatible at M0-02 | engine dev only |
| junit:junit | 4.13.2 | Android `testImplementation` only |

GitHub Actions allowlist, each pinned by full commit SHA:
- `actions/checkout`
- `actions/setup-java`
- `subosito/flutter-action`
- `actions/upload-artifact`
- `reactivecircus/android-emulator-runner` (manual job only)

**Banned:** `http`, `dio`, `receive_sharing_intent`, `sqlite3_flutter_libs` (EOL), `permission_handler`, any `firebase_*`, `sentry*`, analytics, crash-reporting or ads SDKs. **The engine package has zero runtime dependencies.**

## 5. Environment
- Flutter 3.47.9 / Dart 3.13.7 at `~/Apps/flutter-3.47.9/bin`. Android SDK at `~/Android/Sdk`. The host is Linux only, so the target is Android only.
- The host has about 7 GB of RAM. If Gradle's daemon is killed, lower `org.gradle.jvmargs` (for example to `-Xmx2G`), close other apps, and try `--no-daemon`. If it still fails, mark `A-APK` UNVERIFIED and leave CI as the authority.
- Codegen: `dart run build_runner build --delete-conflicting-outputs`. Commit the generated `*.g.dart` files.

## Commands
- Setup: `flutter pub get`
- Test: `flutter test && (cd packages/quish_engine && dart test)`
- Run: `flutter run` (an Android device or emulator)
- Engine CLI: `cd packages/quish_engine && dart run quish_engine:check "<text>"` (from M1-10)

## Module ownership

| Path | Owner role |
|---|---|
| `docs/progress/`, `docs/REQUIREMENTS.md`, `docs/PROJECT_BRIEF.md`, `AGENTS.md` | coordinator |
| `docs/ARCHITECTURE.md`, `docs/API_CONTRACTS.md`, `docs/decisions/`, `docs/plans/` | architect |
| `docs/progress/reviews/` | qa-reviewer |
| `packages/quish_engine/**` | implementation (Antigravity), M0–M2 |
| `lib/**` (except `lib/net/`, `lib/features/expand/`), `test/**`, `drift_schemas/**` | implementation, M3+ |
| `android/**`, `lib/platform/**`, `lib/features/input/**`, `integration_test/**` | implementation, M4 |
| `lib/net/**`, `lib/features/expand/**` | implementation, M5 |
| `.github/**`, `tool/**`, `README.md`, `LICENSE`, `SECURITY.md`, `THIRD_PARTY_NOTICES.md`, `docs/THREAT_MODEL.md`, `docs/RELEASING.md`, `docs/LEARNING.md`, `docs/media/**` | implementation, per task |

Only one writer at a time. Each task's "Files (owned)" list is binding.

## 6. When you finish a milestone
1. Update the Handoff section of `docs/progress/TASKS.md`: last verified state (commands and results), next action, and blockers.
2. Ask for the review named in the milestone's exit gate.
3. **Stop.**
