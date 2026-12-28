import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('source AndroidManifest.xml satisfies hardening invariants', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();

    // allowBackup must be false.
    expect(manifest, contains('android:allowBackup="false"'));

    // Only CAMERA and INTERNET permissions are allowed in the source manifest.
    final permissions = RegExp(r'<uses-permission\s+android:name="([^"]+)"')
        .allMatches(manifest)
        .map((m) => m.group(1)!)
        .toList();
    expect(
      permissions,
      unorderedEquals([
        'android.permission.CAMERA',
        'android.permission.INTERNET',
      ]),
    );

    // Only MainActivity may be exported.
    final exportedComponents = RegExp(
      r'<(?:activity|service|receiver|provider)[^>]*android:exported="true"[^>]*>',
      dotAll: true,
    ).allMatches(manifest).map((m) => m.group(0)!).toList();
    expect(exportedComponents, hasLength(1));
    expect(exportedComponents.single, contains('android:name=".MainActivity"'));

    // Only the launcher filter and the two SEND filters (text/plain, image/*)
    // are allowed.
    final intentFilters = RegExp(
      r'<intent-filter>.*?</intent-filter>',
      dotAll: true,
    ).allMatches(manifest).map((m) => m.group(0)!).toList();
    expect(intentFilters, hasLength(3));
    expect(
      intentFilters.any(
        (f) =>
            f.contains('android.intent.action.MAIN') &&
            f.contains('android.intent.category.LAUNCHER'),
      ),
      isTrue,
    );
    expect(
      intentFilters.any(
        (f) =>
            f.contains('android.intent.action.SEND') &&
            f.contains('android:mimeType="text/plain"'),
      ),
      isTrue,
    );
    expect(
      intentFilters.any(
        (f) =>
            f.contains('android.intent.action.SEND') &&
            f.contains('android:mimeType="image/*"'),
      ),
      isTrue,
    );
  });
}
