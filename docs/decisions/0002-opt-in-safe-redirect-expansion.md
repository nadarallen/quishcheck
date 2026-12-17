# 0002: Opt-in, SSRF-aware redirect expansion

- **Status:** Accepted
- **Date:** 2026-12-16
- **Deciders:** the user (approval), the coordinator, the architect
- **Requirements:** EX-1..EX-6, NF-1, SEC-4, SEC-9
- **Evidence:**
  - the coordinator brief (2026-12-16) keeps expansion
  - critique §4 (DNS rebinding, IPv6 and mapped ranges, the metadata IP) and §5 (cut from v1)
  - the user's pinhttpx project, for the design ideas

## Context
Shorteners hide the real destination, and the only way to see it is to ask the server. That contradicts "offline by default" and it leaks a signal to the attacker (the link was opened). A phone-side SSRF risk also exists: a malicious QR code could point the phone at `192.168.1.1/admin?...` on the user's LAN. The expansion must therefore be:
- opt-in
- side-effect-minimal
- unable to reach internal addresses

## Options considered

| Option | Security | Cost | Complexity | Scalability | Maintainability | Effort |
|---|---|---|---|---|---|---|
| O1 No expansion (critique) | 5: no network at all | 5 | 5 | n/a | 5 | 5 |
| O2 `dart:io` `HttpClient` with a manual hop loop, DNS vetting and IP pinning via `connectionFactory` | 4: blocks private ranges at every hop, closes the rebinding window if pinning works | 5: free | 3: about 300 lines plus tests | 4 | 4: one module, fully faked in tests | 3 |
| O3 `package:http`/`dio` with `followRedirects` on | 1: redirects are followed blindly into the LAN and the body is downloaded | 5 | 5 | 4 | 4 | 5 |
| O4 A remote unshortening API | 2: sends the user's URL to a third party | 2: free tiers vary and need keys | 4 | 5 | 3 | 4 |

- O1: safest, but it loses the shortener story.
- O2: a security showcase, and it fits pinhttpx.
- O3: unacceptable.
- O4: a privacy leak, and it violates free-tier-only and offline-first.

## Decision
O2, strictly opt-in:
- The global setting is off by default.
- Every run needs a single-use `ConsentToken` minted by a confirmation dialog.
- `HEAD`, then a `GET` with `Range: bytes=0-0`. The body is never read.
- At most 5 redirects, ports 80 and 443 only, and hard timeouts.
- Each hop's DNS answers are vetted. The hop is refused if **any** address is blocked, with IPv4-mapped, NAT64 and 6to4 forms unwrapped.
- The connection goes to the vetted IP, with SNI and certificate checks against the host name.
- A `Location` that is not http(s) stops the chain and is never followed.
- Every hop is re-analysed by the engine.

The full contract is in `docs/API_CONTRACTS.md` §3.

**Spike M5-01** proves IP pinning with correct SNI and certificate verification on `dart:io`. One candidate is `connectionFactory` returning `SecureSocket.startConnect` to the IP, with the `host` override. Another is `Socket.startConnect` followed by `SecureSocket.secure(socket, host: hostname)`. If neither works, use the fallback: vet, connect, then check `socket.remoteAddress` before writing the request. The residual TOCTOU window goes in `docs/THREAT_MODEL.md`.

## When to pick otherwise
- **O1** if the M5 timebox (3 days) is exceeded, or if the user wants a "zero network permission" claim. In that case, remove `INTERNET` from the manifest and delete `lib/net/`. M5 is isolated, so nothing else changes.

## Consequences
- **Positive:** a defensible SSRF and DNS-rebinding story on mobile, with an explicit, honest privacy trade-off shown in the UI.
- **Negative / accepted risks:**
  - The `INTERNET` permission is present, so "offline" is a behavioural guarantee (tests and import boundary) and not a permission guarantee.
  - Some shorteners block `HEAD` or bots.
  - Expansion tells the link's owner that someone opened it. The dialog says so.
- **Follow-up tasks:** M5-01 to M5-05, and the threat-model section in M6-02.

## Rejected alternatives
- O3: blind redirects into private networks.
- O4: third-party data sharing and key or cost exposure.
