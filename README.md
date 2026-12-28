# quishcheck

Offline-first Android QR and link risk checker. Nothing is sent over the network by default. If you opt in under Settings and confirm the per-link dialog, the app follows HTTP/HTTPS redirects (HEAD only, without loading page bodies) to inspect the destination; the Android `INTERNET` permission exists solely for this optional check.

## Toolchain

Pinned to Flutter `3.47.9` / Dart `3.13.7` (see `.tool-versions`).

## Status

Milestone M0 scaffold. See `docs/plans/IMPLEMENTATION_PLAN.md` for roadmap and `docs/ARCHITECTURE.md` for design.

## Developer

Export the Drift database schema:

```sh
dart run drift_dev schema dump lib/data/db/app_database.dart drift_schemas/drift_schema_v1.json
```
