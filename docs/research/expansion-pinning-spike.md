# M5-01 Spike: IP pinning with SNI on `dart:io`

- **Slug:** expansion-pinning-spike · **Date:** 2026-12-28 · **Author role:** implementation
- **Decision it feeds:** ADR 0002 (Opt-in safe redirect expansion)

Chosen approach: `HttpClient.connectionFactory` using `Socket.startConnect(pinnedIp, port)` followed by `SecureSocket.secure(socket, host: url.host, context: context)` for `https` (and plain `Socket.startConnect` for `http`).

## What was tried
1. `Socket.startConnect(pinnedIp, port)` + `SecureSocket.secure(socket, host: url.host, context: context)` wrapped in `ConnectionTask.fromSocket(...)` inside `HttpClient.connectionFactory`.
   - For `https`, `SecureSocket.secure` performs the TLS handshake with SNI set to `url.host` and verifies the peer certificate against `url.host` and `context`.
   - For `http`, `Socket.startConnect` connects directly to `pinnedIp` while `HttpClient` sends `Host: <url.host>:<port>`.
   - `url.host` is never resolved via DNS because `connectionFactory` dials `pinnedIp` directly.
   - `badCertificateCallback` is never used.
2. Fallback (not needed if coordinator run confirms): vet DNS, connect normally, check `socket.remoteAddress` before writing.

## Code pattern
```dart
client.connectionFactory = (Uri url, String? proxyHost, int? proxyPort) async {
  final tcpTask = await Socket.startConnect(pinnedIp, url.port);
  if (url.scheme == 'https') {
    final secureFuture = tcpTask.socket.then(
      (socket) => SecureSocket.secure(
        socket,
        host: url.host,
        context: context,
      ),
    );
    return ConnectionTask.fromSocket(secureFuture, tcpTask.cancel);
  }
  return tcpTask;
};
```

## Fixture note
- No private keys or certificates are committed to `test/net/fixtures/` (to satisfy the pre-commit secret scan). Instead, `test/net/pinning_spike_test.dart` generates a throwaway CA and leaf certs (`pin.test`, `other.test` with `subjectAltName`) at runtime via `openssl` in a temporary directory that is deleted in `tearDownAll`.

## Open / to confirm in coordinator run
- Confirm `flutter test test/net/pinning_spike_test.dart` passes in an environment with `openssl` installed (Flutter/Dart could not be executed in the sandbox).
- Assumption to note: `HttpClient` uses the returned `SecureSocket` directly without attempting a second TLS handshake.
