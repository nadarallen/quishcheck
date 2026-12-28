# M5 Expansion Hardening Review

Date: 2026-12-28
Scope: `lib/net/**`, `lib/features/expand/**`, `test/net/**`, `test/features/expand/**`
References: `docs/decisions/0002-opt-in-safe-redirect-expansion.md`, `docs/API_CONTRACTS.md` §3, critique §4.

## What was checked
1. **SSRF address policy (`lib/net/address_policy.dart`)**:
   - IPv4 blocked ranges: `0.0.0.0/8`, `10.0.0.0/8`, `100.64.0.0/10`, `127.0.0.0/8`, `169.254.0.0/16` (including `169.254.169.254`), `172.16.0.0/12`, `192.0.0.0/24`, `192.0.2.0/24`, `192.88.99.0/24`, `192.168.0.0/16`, `198.18.0.0/15`, `198.51.100.0/24`, `203.0.113.0/24`, `224.0.0.0/4`, `240.0.0.0/4` (including `255.255.255.255/32`).
   - IPv6 blocked ranges: `::/128`, `::1/128`, `100::/64`, `2001::/32` (Teredo), `2001:db8::/32`, `fc00::/7`, `fe80::/10`, `fec0::/10`, `ff00::/8`, plus non-`2000::/3` addresses.
   - Wrapped IPv4-in-IPv6 forms: `::ffff:0:0/96` (IPv4-mapped), `64:ff9b::/96` (NAT64), `2002::/16` (6to4) unwrap the embedded IPv4 and evaluate it against the IPv4 list.
   - Scoped/zoned addresses containing `%` are rejected.
2. **DNS rebinding and pinning (`lib/net/safe_http_transport.dart`, `lib/features/expand/expansion_service.dart`)**:
   - Every hop resolves its host via `AddressResolver.lookup` and refuses the hop if **any** returned address is blocked.
   - Only `addresses.first` is passed to `HttpTransport.head` / `getFirstByte` as `pinned`.
   - `SafeHttpTransport` uses `connectionFactory` with `RawSocket.startConnect(pinned, port)` + `RawSecureSocket.secure(raw, host: target.host)` for HTTPS and `Socket.startConnect(pinned, port)` for HTTP, with `findProxy = (_) => 'DIRECT'`, avoiding a second DNS lookup.
   - Subsequent hops to the same hostname re-run `lookup` and `AddressPolicy.isBlocked`.
3. **Protocol, limits, and consent (`lib/features/expand/expansion_service.dart`, `lib/features/expand/models.dart`)**:
   - Off by default; requires single-use, 60-second `ConsentToken` bound to the start URL.
   - `http`/`https` only, ports `80`/`443` only, `HEAD` then `GET` with `Range: bytes=0-0` on `405`/`501`, body never read, `followRedirects = false`, `persistentConnection = false`.
   - Max 5 redirects (6 requests), 4 s connect, 5 s per hop, 15 s total.
   - Non-http(s) `Location` stops the chain as `StopReason.nonHttpLocation` and is never followed.
4. **Log, JSON, and UI safety**:
   - No `print` or `debugPrint` in `lib/net/` or `lib/features/expand/`.
   - `SafeNetClient` catches `CancelledException`, `TimeoutException`, `HandshakeException`, `TlsException`, `SocketException`, and generic exceptions, mapping them to `NetStopReason` without forwarding raw exception messages.
   - `ExpansionResult.toJson()` and `Hop.toJson()` contain only URLs, status codes, pinned IP strings, elapsed ms, stop reason, and engine verdict/score.

## What was fixed
- **`lib/net/address_policy.dart`**: Padded the `100::/64` `_Prefix` entry from 2 bytes to 8 bytes (`[0x01, 0x00, 0, 0, 0, 0, 0, 0]`) so `_matchesPrefix` cannot throw `RangeError` regardless of rule ordering. Added `@visibleForTesting` `AddressPolicy.arePrefixTablesValid()` to verify every prefix entry has at least `bits` bits of byte data.
- **`test/net/ssrf_matrix_test.dart`**: Added table-driven SSRF matrix covering all IPv4, IPv6, and wrapped ranges across (a) start lookup, (b) redirect lookup, (c) IP literal URL, and (d) second of two lookup results, plus DNS rebinding, prefix table validation, and no-exception-leak checks.

## Residual risks for `docs/THREAT_MODEL.md`
- **Attacker-controlled public endpoints**: Expansion reveals the user's IP address and `quishcheck/<version>` User-Agent to the target server and any redirectors in the chain (mitigated by opt-in setting + per-run `ConfirmExpandDialog`).
- **Dual-stack / multi-A-record timing**: If a domain returns multiple public IPs and the first is unreachable, `SafeNetClient` does not fall back to the second IP; this is intentional to prevent fallback to an unpinned address, at the cost of occasional availability failures on broken dual-stack hosts.
- **OS-level DNS cache poisoning**: `SystemAddressResolver` relies on platform `InternetAddress.lookup`; if the device's local resolver is compromised, public-looking responses could be spoofed, though private/reserved IPs are still blocked by `AddressPolicy`.
