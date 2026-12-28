import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quishcheck/platform/share_channel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('parseSharePayload', () {
    test('parses valid text payload', () {
      final payload = parseSharePayload({
        'kind': 'text',
        'text': 'https://example.test/login',
        'truncated': false,
      });
      expect(payload, isA<ShareText>());
      final text = payload as ShareText;
      expect(text.text, 'https://example.test/login');
      expect(text.truncated, isFalse);
    });

    test('parses error payloads', () {
      expect(
        parseSharePayload({'kind': 'error', 'error': 'too_large'}),
        isA<ShareError>().having(
          (e) => e.code,
          'code',
          ShareErrorCode.tooLarge,
        ),
      );
      expect(
        parseSharePayload({'kind': 'error', 'error': 'unsupported_mime'}),
        isA<ShareError>().having(
          (e) => e.code,
          'code',
          ShareErrorCode.unsupportedMime,
        ),
      );
      expect(
        parseSharePayload({'kind': 'error', 'error': 'unreadable'}),
        isA<ShareError>().having(
          (e) => e.code,
          'code',
          ShareErrorCode.unreadable,
        ),
      );
    });

    test('malformed map yields unreadable error', () {
      expect(
        parseSharePayload('not a map'),
        isA<ShareError>().having(
          (e) => e.code,
          'code',
          ShareErrorCode.unreadable,
        ),
      );
      expect(
        parseSharePayload({'kind': 'text', 'text': 123, 'truncated': false}),
        isA<ShareError>().having(
          (e) => e.code,
          'code',
          ShareErrorCode.unreadable,
        ),
      );
      expect(
        parseSharePayload({'kind': 'unknown'}),
        isA<ShareError>().having(
          (e) => e.code,
          'code',
          ShareErrorCode.unreadable,
        ),
      );
    });
  });

  group('ShareChannel', () {
    const methodChannel = MethodChannel('quishcheck/share/v1');

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(methodChannel, null);
    });

    test('getInitialShare returns null when plugin is missing', () async {
      final channel = ShareChannel();
      expect(await channel.getInitialShare(), isNull);
    });

    test('getInitialShare returns parsed ShareText from platform', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(methodChannel, (call) async {
            if (call.method == 'getInitialShare') {
              return {
                'kind': 'text',
                'text': 'https://example.test/',
                'truncated': true,
              };
            }
            return null;
          });

      final channel = ShareChannel();
      final payload = await channel.getInitialShare();
      expect(payload, isA<ShareText>());
      final text = payload! as ShareText;
      expect(text.text, 'https://example.test/');
      expect(text.truncated, isTrue);
    });
  });
}
