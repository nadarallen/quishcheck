# M5 Security Review: Opt-in Redirect Expansion

Verdict: PASS

## Findings

No blockers, major findings, or minor findings were identified in the M5 implementation (`lib/net/` and `lib/features/expand/`).

- **SSRF & Address Policy (`lib/net/address_policy.dart`, `lib/net/safe_http_transport.dart`)**: All required IPv4 and IPv6 blocked ranges (loopback, private, link-local, CGNAT, multicast, reserved, documentation, metadata `169.254.169.254`, ULA, Teredo, 6to4, NAT64, IPv4-mapped) are enforced. `SafeNetClient.fetchHop` refuses the hop if *any* resolved address is blocked, rejects scoped/zoned addresses (`%`), trailing dots, and numeric/hex host obfuscations, and pins the connection to the vetted `InternetAddress` via `HttpClient.connectionFactory` (`RawSocket.startConnect` / `Socket.startConnect`) so no second DNS lookup occurs.
- **TLS & Certificate Verification (`lib/net/safe_http_transport.dart:175-179`)**: `RawSecureSocket.secure` is called with `host: target.host` and without overriding `badCertificateCallback`, preserving SNI and hostname verification against the URL host while connecting to the pinned IP.
- **Consent & Offline Default (`lib/features/expand/models.dart`, `lib/features/expand/confirm_expand_dialog.dart`, `lib/features/expand/expansion_service.dart`)**: Expansion is off by default (`SettingsRepository.defaultExpansionEnabled = false`). `ConsentToken` is minted only by `ConfirmExpandDialog`, is single-use, expires after 60 s, and is bound to the start URL. `ExpansionService.expand` consumes the token and checks `_isEnabled()` before any network call.
- **Bounds & Data Handling (`lib/net/safe_http_transport.dart`, `lib/features/expand/expansion_service.dart`)**: Enforces `http`/`https` only, ports 80/443 only, max 5 redirects (6 requests), 4 s connect timeout, 5 s per-hop timeout, 15 s total timeout, `HEAD` with `GET Range: bytes=0-0` fallback on 405/501, no body reads, immediate socket teardown in `finally`, `findProxy = (_) => 'DIRECT'`, no cookies/Referer/userInfo, `Location` capped at 4096 chars / single header, and no raw exception text surfaced to UI or DB.

## Requirement Coverage (EX-1 to EX-6)

- **EX-1**: Covered (`SettingsRepository`, `SettingsPage`, `ConfirmExpandDialog`, `ExpansionService.expand`, `VerdictPage._expandRedirects`).
- **EX-2**: Covered (`SafeHttpTransport._send`, `SafeNetClient.fetchHop`, `ExpansionService.expand`).
- **EX-3**: Covered (`AddressPolicy.isBlocked`, `SafeNetClient.fetchHop`, `SafeHttpTransport._send`).
- **EX-4**: Covered (`ExpansionService.expand` stops on non-http(s) `Location` with `StopReason.nonHttpLocation` and sets `terminalNonHttp` without following).
- **EX-5**: Covered (`ExpansionService.expand` analyzes every hop and terminal URL via `QuishEngine.analyze`; `ExpandResultView` renders each hop and stop reason).
- **EX-6**: Covered (`VerdictPage` stores `ExpansionResult.toJson()` when history is enabled).

## Missing Tests

None identified by static inspection; test files exist for `address_policy_test.dart`, `ssrf_matrix_test.dart`, `pinning_spike_test.dart`, `raw_secure_socket_adapter_test.dart`, `safe_http_transport_test.dart`, `expansion_service_test.dart`, `expansion_ui_test.dart`, and `no_network_test.dart`.

## What Could Not Be Verified

- `git diff 524315a..HEAD` (`.git` is not a valid repository in this sandbox).
- `flutter analyze --fatal-infos`, `flutter test`, and `dart format --output=none --set-exit-if-changed .` (Flutter/Dart toolchain unavailable in this sandbox).
