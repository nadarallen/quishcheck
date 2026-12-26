import 'package:flutter_test/flutter_test.dart';
import 'package:quishcheck/platform/guarded_launcher.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  test('guarded launcher refuses upi, intent, tel, javascript', () async {
    var called = false;
    final launcher = UrlLauncherGuardedLauncher(
      launchFn: (uri, {mode = LaunchMode.platformDefault}) async {
        called = true;
        return true;
      },
    );

    final badUris = [
      Uri.parse('upi://pay?pa=merchant@bank'),
      Uri.parse('intent://scan/#Intent;end'),
      Uri.parse('tel:+1234567890'),
      Uri.parse('javascript:alert(1)'),
      Uri.parse('https://user:pass@example.com/login'),
    ];

    for (final uri in badUris) {
      final result = await launcher.open(OpenConfirmation.confirmed(uri));
      expect(result, isFalse, reason: 'Should refuse $uri');
    }
    expect(called, isFalse);
  });

  test(
    'guarded launcher allows confirmed https with externalApplication',
    () async {
      LaunchMode? usedMode;
      Uri? usedUri;
      final launcher = UrlLauncherGuardedLauncher(
        launchFn: (uri, {mode = LaunchMode.platformDefault}) async {
          usedUri = uri;
          usedMode = mode;
          return true;
        },
      );

      final uri = Uri.parse('https://example.com/path');
      final result = await launcher.open(OpenConfirmation.confirmed(uri));

      expect(result, isTrue);
      expect(usedUri, uri);
      expect(usedMode, LaunchMode.externalApplication);
    },
  );
}
