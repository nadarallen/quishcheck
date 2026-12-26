import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:quishcheck/platform/exporter.dart';

void main() {
  test('failed share still deletes the export file', () async {
    final tempDir = await Directory.systemTemp.createTemp(
      'quishcheck_exporter_test_',
    );
    addTearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    final exporter = SharePlusExporter(
      getCacheDir: () async => tempDir,
      shareFile: (_) async => throw StateError('share failed'),
    );

    await expectLater(
      exporter.exportHistory(
        filename: 'quishcheck-history-20261216-1000.json',
        bytes: Uint8List.fromList([1, 2, 3]),
      ),
      throwsStateError,
    );

    final remaining = await tempDir.list().toList();
    expect(remaining, isEmpty);
  });
}
