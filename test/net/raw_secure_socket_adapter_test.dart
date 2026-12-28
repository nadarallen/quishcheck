import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:quishcheck/net/raw_secure_socket_adapter.dart';

class _TestCert {
  _TestCert._(this.dir, this.caBytes, this.certBytes, this.keyBytes);

  final Directory dir;
  final List<int> caBytes;
  final List<int> certBytes;
  final List<int> keyBytes;

  static _TestCert generate() {
    final versionCheck = Process.runSync('openssl', ['version']);
    if (versionCheck.exitCode != 0) {
      fail('openssl is required: ${versionCheck.stderr}');
    }

    final dir = Directory.systemTemp.createTempSync('quishcheck_adapter_test_');

    void runOpenssl(List<String> args) {
      final res = Process.runSync('openssl', args, workingDirectory: dir.path);
      if (res.exitCode != 0) {
        fail('openssl ${args.join(' ')} failed: ${res.stderr}');
      }
    }

    runOpenssl(['genrsa', '-out', 'ca.key', '2048']);
    runOpenssl([
      'req',
      '-x509',
      '-new',
      '-nodes',
      '-key',
      'ca.key',
      '-sha256',
      '-days',
      '1',
      '-subj',
      '/CN=quishcheck-test-ca',
      '-out',
      'ca.crt',
    ]);

    File('${dir.path}/leaf.ext').writeAsStringSync(
      'authorityKeyIdentifier=keyid,issuer\n'
      'basicConstraints=CA:FALSE\n'
      'keyUsage=digitalSignature,keyEncipherment\n'
      'extendedKeyUsage=serverAuth\n'
      'subjectAltName=DNS:pin.test\n',
    );
    runOpenssl(['genrsa', '-out', 'leaf.key', '2048']);
    runOpenssl([
      'req',
      '-new',
      '-key',
      'leaf.key',
      '-subj',
      '/CN=pin.test',
      '-out',
      'leaf.csr',
    ]);
    runOpenssl([
      'x509',
      '-req',
      '-in',
      'leaf.csr',
      '-CA',
      'ca.crt',
      '-CAkey',
      'ca.key',
      '-CAcreateserial',
      '-out',
      'leaf.crt',
      '-days',
      '1',
      '-sha256',
      '-extfile',
      'leaf.ext',
    ]);

    return _TestCert._(
      dir,
      File('${dir.path}/ca.crt').readAsBytesSync(),
      File('${dir.path}/leaf.crt').readAsBytesSync(),
      File('${dir.path}/leaf.key').readAsBytesSync(),
    );
  }

  void dispose() {
    if (dir.existsSync()) {
      dir.deleteSync(recursive: true);
    }
  }
}

void main() {
  late _TestCert certs;
  late SecurityContext serverContext;
  late SecurityContext clientContext;

  setUpAll(() {
    certs = _TestCert.generate();
    serverContext = SecurityContext()
      ..useCertificateChainBytes(certs.certBytes)
      ..usePrivateKeyBytes(certs.keyBytes);
    clientContext = SecurityContext()
      ..setTrustedCertificatesBytes(certs.caBytes);
  });

  tearDownAll(() {
    certs.dispose();
  });

  group('RawSecureSocketAdapter', () {
    test('1 MB written arrives complete and in order', () async {
      const totalBytes = 1024 * 1024;
      final server = await SecureServerSocket.bind(
        InternetAddress.loopbackIPv4,
        0,
        serverContext,
      );
      addTearDown(() => server.close());

      final received = BytesBuilder(copy: false);
      final serverDone = Completer<void>();
      server.listen((client) {
        client.listen(
          received.add,
          onDone: () {
            client.close();
            if (!serverDone.isCompleted) serverDone.complete();
          },
          onError: (Object e, StackTrace st) {
            if (!serverDone.isCompleted) serverDone.completeError(e, st);
          },
        );
      });

      final raw = await RawSocket.connect(
        InternetAddress.loopbackIPv4,
        server.port,
      );
      final secured = await RawSecureSocket.secure(
        raw,
        host: 'pin.test',
        context: clientContext,
      );
      final adapter = RawSecureSocketAdapter(secured);

      final payload = Uint8List(totalBytes);
      for (var i = 0; i < totalBytes; i++) {
        payload[i] = i & 0xff;
      }

      adapter.add(payload);
      await adapter.close();
      await serverDone.future.timeout(const Duration(seconds: 10));

      final actual = received.takeBytes();
      expect(actual.length, totalBytes);
      for (var i = 0; i < totalBytes; i++) {
        if (actual[i] != (i & 0xff)) {
          fail('Mismatch at byte $i: expected ${i & 0xff}, got ${actual[i]}');
        }
      }
    });

    test('1 MB received arrives complete', () async {
      const totalBytes = 1024 * 1024;
      final server = await SecureServerSocket.bind(
        InternetAddress.loopbackIPv4,
        0,
        serverContext,
      );
      addTearDown(() => server.close());

      final payload = Uint8List(totalBytes);
      for (var i = 0; i < totalBytes; i++) {
        payload[i] = (i * 7) & 0xff;
      }

      server.listen((client) async {
        client.add(payload);
        await client.close();
      });

      final raw = await RawSocket.connect(
        InternetAddress.loopbackIPv4,
        server.port,
      );
      final secured = await RawSecureSocket.secure(
        raw,
        host: 'pin.test',
        context: clientContext,
      );
      final adapter = RawSecureSocketAdapter(secured);

      final received = BytesBuilder(copy: false);
      await for (final chunk in adapter) {
        received.add(chunk);
      }

      final actual = received.takeBytes();
      expect(actual.length, totalBytes);
      for (var i = 0; i < totalBytes; i++) {
        if (actual[i] != ((i * 7) & 0xff)) {
          fail('Mismatch at byte $i');
        }
      }
      adapter.destroy();
    });

    test('destroy() twice is harmless and server sees the end', () async {
      final server = await SecureServerSocket.bind(
        InternetAddress.loopbackIPv4,
        0,
        serverContext,
      );
      addTearDown(() => server.close());

      final serverClosed = Completer<void>();
      server.listen((client) {
        client.listen(
          (_) {},
          onDone: () {
            if (!serverClosed.isCompleted) serverClosed.complete();
          },
          onError: (_) {
            if (!serverClosed.isCompleted) serverClosed.complete();
          },
        );
      });

      final raw = await RawSocket.connect(
        InternetAddress.loopbackIPv4,
        server.port,
      );
      final secured = await RawSecureSocket.secure(
        raw,
        host: 'pin.test',
        context: clientContext,
      );
      final adapter = RawSecureSocketAdapter(secured);

      adapter.destroy();
      adapter.destroy();

      await adapter.done.timeout(const Duration(seconds: 2));
      await serverClosed.future.timeout(const Duration(seconds: 2));
    });
  });
}
