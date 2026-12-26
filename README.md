# quishcheck

Offline-first Android QR and link risk checker.

## Toolchain

Pinned to Flutter `3.47.4` / Dart `3.13.3` (see `.tool-versions`).

## Status

Milestone M0 scaffold. See `docs/plans/IMPLEMENTATION_PLAN.md` for roadmap and `docs/ARCHITECTURE.md` for design.

## Developer

Export the Drift database schema:

```sh
dart run drift_dev schema dump lib/data/db/app_database.dart drift_schemas/drift_schema_v1.json
```
