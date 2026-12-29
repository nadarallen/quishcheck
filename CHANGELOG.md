# Changelog

## 1.0.0 (not released yet)

Initial release of **quishcheck**, an offline-first Android QR code and link risk checker.

### Analysis engine
- Offline, deterministic risk scoring (`0`–`100`) with `No flags`, `Caution`, and `Dangerous` verdicts (never claims "safe").
- URL rules: dangerous schemes (`javascript:`, `data:`, `file:`, `intent:`), plain `http`, IP-literal hosts (decimal, octal, hex), userinfo (`brand@evil`), non-standard ports, percent-encoded hosts, deep subdomains, long hosts, lure keywords, and `.apk` downloads.
- IDN and homograph detection: Punycode decoding, mixed-script labels, Unicode confusable skeletons, and Damerau–Levenshtein typosquatting against bundled brand domains using the Public Suffix List.
- UPI and payment payload checks: `upi://pay` parameter validation (missing/duplicate `pa`, invalid VPA syntax, pre-filled `am`, lure words in `tn`, brand in `pn` with personal VPA, unknown PSP handle, non-INR `cu`), plus `paymentDeepLink` detection (`upi://collect`, `tez://`, `phonepe://`, `paytmmp://`, `intent://…upi`).
- Bidi/control character detection, 4,096-character input cap (`INPUT-TOO-LONG`), and user allow/deny lists.

### App and inputs
- Rear-camera QR scanner with pre-permission rationale screen, paste/type input, and Android share-sheet target for `text/plain` and `image/*`.
- Verdict screen with registrable-domain/VPA highlighting, severity-sorted findings, copy-to-clipboard, and gated "Open in browser" (`http`/`https` only, with host confirmation and extra risk acknowledgement for `Dangerous`). UPI and payment deep links are copy-only.
- Local Drift history (list, search, details, delete, pause, 90-day retention, JSON export via share sheet), allow/deny list management, privacy screen, and Material 3 light/dark themes.

### Opt-in redirect expansion
- Disabled by default; requires enabling in settings and per-link confirmation.
- `HEAD` with `Range: bytes=0-0` `GET` fallback on `405`/`501`, max 5 hops, strict timeouts, no cookies/Referer/credentials, and SSRF protection blocking private/loopback/link-local/CGNAT/reserved/metadata IPs.

### Known limits
- Universal release APK is 78.1 MB (above the 40 MB NF-7 target; ABI splitting or an exception is pending owner decision).
- Bundled ML Kit barcode scanning merges `ACCESS_NETWORK_STATE` and `com.google.android.datatransport` components (pending owner decision on stripping).
- Physical phone verification (camera, first permission prompt, real share sheet, TalkBack) and GitHub release CI have not been run yet.
