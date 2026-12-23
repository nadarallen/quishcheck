# quish_engine

Pure-Dart, deterministic QR and link risk analysis engine for **quishcheck**.
Zero runtime dependencies and no network or filesystem I/O in `lib/`.

## Usage (CLI)

From `packages/quish_engine`:

```bash
dart run quish_engine:check "<text>"
dart run quish_engine:check --json "<text>"
```

Exit codes:

- `0` — `noFlags` (score 0–19)
- `1` — `caution` (score 20–49)
- `2` — `dangerous` (score ≥ 50 or any critical finding)
- `64` — usage error

## Known limitations (M1)

- **IDNA / Unicode normalisation**: NFC and full UTS #46 mapping are not
  applied; pre-IDNA normalisation maps ideographic/full-width dots (`U+3002`,
  `U+FF0E`, `U+FF61`) and full-width ASCII (`U+FF01`–`U+FF5E`), and strips
  `U+00AD`, `U+200B`, and `U+FEFF`.
- **PSL scope**: Bundles the Public Suffix List ICANN section only (private
  domains such as `uk.com` or `github.io` are not split as public suffixes).
- **UPI and non-URL payload rules**: Scheduled for M2.
