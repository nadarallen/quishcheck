import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Generates a throwaway CA and leaf certificates at runtime using `openssl`
/// so no private keys are ever committed to the repository.
class _TestCerts {
  _TestCerts._(
    this.dir,
    this.caBytes,
    this.pinCertBytes,
    this.pinKeyBytes,
    this.otherCertBytes,
    this.otherKeyBytes,
  );

  final Directory dir;
  final List<int> caBytes;
  final List<int> pinCertBytes;
  final List<int> pinKeyBytes;
  final List<int> otherCertBytes;
  final List<int> otherKeyBytes;

  static _TestCerts generate() {
    final versionCheck = Process.runSync('openssl', ['version']);
    if (versionCheck.exitCode != 0) {
      fail(
        'openssl is required to run pinning_spike_test.dart: '
        '${versionCheck.stderr}',
      );
    }

    final dir = Directory.systemTemp.createTempSync('quishcheck_pin_spike_');

    void runOpenssl(List<String> args) {
      final res = Process.runSync('openssl', args, workingDirectory: dir.path);
      if (res.exitCode != 0) {
        fail(
          'openssl ${args.join(' ')} failed (${res.exitCode}): '
          '${res.stderr}',
        );
      }
    }

    // 1. Generate CA key and self-signed cert.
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

    void makeLeaf(String name, String host) {
      final extFile = File('${dir.path}/$name.ext');
      extFile.writeAsStringSync(
        'authorityKeyIdentifier=keyid,issuer\n'
        'basicConstraints=CA:FALSE\n'
        'keyUsage=digitalSignature,keyEncipherment\n'
        'extendedKeyUsage=serverAuth\n'
        'subjectAltName=DNS:$host\n',
      );
      runOpenssl(['genrsa', '-out', '$name.key', '2048']);
      runOpenssl([
        'req',
        '-new',
        '-key',
        '$name.key',
        '-subj',
        '/CN=$host',
        '-out',
        '$name.csr',
      ]);
      runOpenssl([
        'x509',
        '-req',
        '-in',
        '$name.csr',
        '-CA',
        'ca.crt',
        '-CAkey',
        'ca.key',
        '-CAcreateserial',
        '-out',
        '$name.crt',
        '-days',
        '1',
        '-sha256',
        '-extfile',
        '$name.ext',
      ]);
    }

    makeLeaf('pin', 'pin.test');
    makeLeaf('other', 'other.test');

    return _TestCerts._(
      dir,
      File('${dir.path}/ca.crt').readAsBytesSync(),
      File('${dir.path}/pin.crt').readAsBytesSync(),
      File('${dir.path}/pin.key').readAsBytesSync(),
      File('${dir.path}/other.crt').readAsBytesSync(),
      File('${dir.path}/other.key').readAsBytesSync(),
    );
  }

  void dispose() {
    try {
      dir.deleteSync(recursive: true);
    } catch (_) {
      // Best-effort cleanup of temp directory.
    }
  }
}

HttpClient _pinnedClient({
  required InternetAddress pinnedIp,
  SecurityContext? context,
}) {
  final client = HttpClient(context: context);
  client.connectionFactory =
      (Uri url, String? proxyHost, int? proxyPort) async {
        final port = url.port;
        final tcpTask = await Socket.startConnect(pinnedIp, port);
        if (url.scheme == 'https') {
          final secureFuture = tcpTask.socket.then(
            (socket) =>
                SecureSocket.secure(socket, host: url.host, context: context),
          );
          return ConnectionTask.fromSocket(secureFuture, tcpTask.cancel);
        }
        return tcpTask;
      };
  return client;
}

void main() {
  late _TestCerts certs;

  setUpAll(() {
    certs = _TestCerts.generate();
  });

  tearDownAll(() {
    certs.dispose();
  });

  test('HTTPS pinning: right SNI/SAN host passes without DNS lookup', () async {
    final serverContext = SecurityContext()
      ..useCertificateChainBytes(certs.pinCertBytes)
      ..usePrivateKeyBytes(certs.pinKeyBytes);
    final server = await HttpServer.bindSecure(
      InternetAddress.loopbackIPv4,
      0,
      serverContext,
    );
    addTearDown(() => server.close(force: true));

    String? receivedHost;
    server.listen((req) async {
      receivedHost = req.headers.value(HttpHeaders.hostHeader);
      req.response
        ..statusCode = HttpStatus.ok
        ..write('ok');
      await req.response.close();
    });

    final clientContext = SecurityContext()
      ..setTrustedCertificatesBytes(certs.caBytes);
    final client = _pinnedClient(
      pinnedIp: InternetAddress.loopbackIPv4,
      context: clientContext,
    );
    addTearDown(() => client.close(force: true));

    final req = await client.getUrl(
      Uri.parse('https://pin.test:${server.port}/'),
    );
    final resp = await req.close();
    final body = await resp.transform(utf8.decoder).join();

    expect(resp.statusCode, HttpStatus.ok);
    expect(body, 'ok');
    expect(receivedHost, 'pin.test:${server.port}');
  });

  test('HTTPS pinning: wrong-host certificate fails handshake', () async {
    final serverContext = SecurityContext()
      ..useCertificateChainBytes(certs.otherCertBytes)
      ..usePrivateKeyBytes(certs.otherKeyBytes);
    final server = await HttpServer.bindSecure(
      InternetAddress.loopbackIPv4,
      0,
      serverContext,
    );
    addTearDown(() => server.close(force: true));
    server.listen((req) => req.response.close());

    final clientContext = SecurityContext()
      ..setTrustedCertificatesBytes(certs.caBytes);
    final client = _pinnedClient(
      pinnedIp: InternetAddress.loopbackIPv4,
      context: clientContext,
    );
    addTearDown(() => client.close(force: true));

    await expectLater(() async {
      final req = await client.getUrl(
        Uri.parse('https://pin.test:${server.port}/'),
      );
      await req.close();
    }(), throwsA(isA<HandshakeException>()));
  });

  test('HTTPS pinning: untrusted CA fails handshake', () async {
    final serverContext = SecurityContext()
      ..useCertificateChainBytes(certs.pinCertBytes)
      ..usePrivateKeyBytes(certs.pinKeyBytes);
    final server = await HttpServer.bindSecure(
      InternetAddress.loopbackIPv4,
      0,
      serverContext,
    );
    addTearDown(() => server.close(force: true));
    server.listen((req) => req.response.close());

    // Empty SecurityContext does not trust our test CA.
    final untrustedContext = SecurityContext();
    final client = _pinnedClient(
      pinnedIp: InternetAddress.loopbackIPv4,
      context: untrustedContext,
    );
    addTearDown(() => client.close(force: true));

    await expectLater(() async {
      final req = await client.getUrl(
        Uri.parse('https://pin.test:${server.port}/'),
      );
      await req.close();
    }(), throwsA(isA<HandshakeException>()));
  });

  test('HTTP pinning: dials pinned IP and sends Host header', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));

    String? receivedHost;
    server.listen((req) async {
      receivedHost = req.headers.value(HttpHeaders.hostHeader);
      req.response
        ..statusCode = HttpStatus.ok
        ..write('plain-ok');
      await req.response.close();
    });

    final client = _pinnedClient(pinnedIp: InternetAddress.loopbackIPv4);
    addTearDown(() => client.close(force: true));

    final req = await client.getUrl(
      Uri.parse('http://pin.test:${server.port}/'),
    );
    final resp = await req.close();
    final body = await resp.transform(utf8.decoder).join();

    expect(resp.statusCode, HttpStatus.ok);
    expect(body, 'plain-ok');
    expect(receivedHost, 'pin.test:${server.port}');
  });
}
