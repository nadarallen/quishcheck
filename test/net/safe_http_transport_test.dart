import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:quishcheck/net/safe_http_transport.dart';

void main() {
  group('SafeHttpTransport', () {
    test(
      'never reads body (server streams 10 MB, under 64 KB received)',
      () async {
        final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close());

        var bytesWritten = 0;
        final chunk = List<int>.filled(4 * 1024, 0x41);
        final closedCompleter = Completer<void>();

        server.listen((socket) async {
          socket.listen(
            (_) {},
            onDone: () {
              if (!closedCompleter.isCompleted) closedCompleter.complete();
            },
            onError: (_) {
              if (!closedCompleter.isCompleted) closedCompleter.complete();
            },
          );
          socket.write(
            'HTTP/1.1 200 OK\r\n'
            'Content-Length: 10485760\r\n'
            'Connection: close\r\n\r\n',
          );
          await socket.flush();

          for (var i = 0; i < 2560; i++) {
            if (closedCompleter.isCompleted) break;
            try {
              socket.add(chunk);
              bytesWritten += chunk.length;
              await socket.flush();
            } catch (_) {
              break;
            }
            await Future<void>.delayed(const Duration(milliseconds: 20));
          }
          if (!closedCompleter.isCompleted) closedCompleter.complete();
        });

        final transport = SafeHttpTransport();
        final uri = Uri.parse('http://example.test:${server.port}/large');
        final response = await transport.getFirstByte(
          uri,
          InternetAddress.loopbackIPv4,
          timeout: const Duration(seconds: 5),
        );

        expect(response.statusCode, 200);
        await closedCompleter.future.timeout(const Duration(seconds: 2));
        expect(bytesWritten, lessThan(64 * 1024));
      },
    );

    test('no cookie or referer sent', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));

      String? cookieHeader;
      String? refererHeader;
      String? userAgentHeader;
      String? acceptEncodingHeader;

      server.listen((request) async {
        cookieHeader = request.headers.value(HttpHeaders.cookieHeader);
        refererHeader = request.headers.value(HttpHeaders.refererHeader);
        userAgentHeader = request.headers.value(HttpHeaders.userAgentHeader);
        acceptEncodingHeader = request.headers.value(
          HttpHeaders.acceptEncodingHeader,
        );
        request.response.statusCode = 204;
        await request.response.close();
      });

      final transport = SafeHttpTransport();
      final uri = Uri.parse('http://example.test:${server.port}/check');
      final response = await transport.head(
        uri,
        InternetAddress.loopbackIPv4,
        timeout: const Duration(seconds: 5),
      );

      expect(response.statusCode, 204);
      expect(cookieHeader, isNull);
      expect(refererHeader, isNull);
      expect(userAgentHeader, startsWith('quishcheck/'));
      expect(acceptEncodingHeader, 'identity');
    });

    test('per-hop timeout throws TimeoutException', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));

      final completer = Completer<void>();
      addTearDown(() {
        if (!completer.isCompleted) completer.complete();
      });

      server.listen((request) async {
        await completer.future;
      });

      final transport = SafeHttpTransport();
      final uri = Uri.parse('http://example.test:${server.port}/slow');
      await expectLater(
        transport.head(
          uri,
          InternetAddress.loopbackIPv4,
          timeout: const Duration(milliseconds: 50),
        ),
        throwsA(isA<TimeoutException>()),
      );
    });

    test(
      'cancel in-flight request destroys socket and returns quickly',
      () async {
        final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close());

        final closedCompleter = Completer<void>();
        server.listen((socket) {
          socket.listen(
            (_) {},
            onDone: () {
              if (!closedCompleter.isCompleted) closedCompleter.complete();
            },
            onError: (_) {
              if (!closedCompleter.isCompleted) closedCompleter.complete();
            },
          );
        });

        final cancelCompleter = Completer<void>();
        Timer(const Duration(milliseconds: 50), cancelCompleter.complete);

        final transport = SafeHttpTransport();
        final uri = Uri.parse('http://example.test:${server.port}/hang');
        final watch = Stopwatch()..start();

        await expectLater(
          transport.head(
            uri,
            InternetAddress.loopbackIPv4,
            timeout: const Duration(seconds: 5),
            cancelSignal: cancelCompleter.future,
          ),
          throwsA(isA<CancelledException>()),
        );

        expect(watch.elapsedMilliseconds, lessThan(1000));
        await closedCompleter.future.timeout(const Duration(seconds: 2));
      },
    );

    test('TLS handshake that hangs destroys socket on timeout', () async {
      final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close());

      final closedCompleter = Completer<void>();
      server.listen((socket) {
        // Accept TCP connection and stay silent so TLS handshake hangs.
        socket.listen(
          (_) {},
          onDone: () {
            if (!closedCompleter.isCompleted) closedCompleter.complete();
          },
          onError: (_) {
            if (!closedCompleter.isCompleted) closedCompleter.complete();
          },
        );
      });

      final transport = SafeHttpTransport();
      final uri = Uri.parse('https://example.test:${server.port}/tls-hang');

      await expectLater(
        transport.head(
          uri,
          InternetAddress.loopbackIPv4,
          timeout: const Duration(milliseconds: 50),
        ),
        throwsA(isA<TimeoutException>()),
      );

      await closedCompleter.future.timeout(const Duration(seconds: 2));
    });
  });
}
