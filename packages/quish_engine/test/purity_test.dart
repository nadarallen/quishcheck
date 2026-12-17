import 'dart:io';

import 'package:test/test.dart';

const _allowedDartLibraries = {
  'dart:core',
  'dart:collection',
  'dart:convert',
  'dart:math',
  'dart:typed_data',
};

final _directiveRegex = RegExp(
  r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''',
  multiLine: true,
);

void main() {
  test('engine lib imports only allowed dart: libraries', () {
    final libDir =
        Directory('lib').existsSync() && File('pubspec.yaml').existsSync()
        ? Directory('lib')
        : Directory('packages/quish_engine/lib');
    expect(libDir.existsSync(), isTrue, reason: 'lib directory not found');

    final files = libDir
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();
    expect(files, isNotEmpty);

    for (final file in files) {
      final source = file.readAsStringSync();
      for (final match in _directiveRegex.allMatches(source)) {
        final uri = match.group(1)!;
        if (uri.startsWith('dart:')) {
          expect(
            _allowedDartLibraries.contains(uri),
            isTrue,
            reason: '${file.path} imports disallowed $uri',
          );
        } else if (uri.startsWith('package:')) {
          expect(
            uri.startsWith('package:quish_engine/'),
            isTrue,
            reason: '${file.path} imports disallowed $uri',
          );
        }
      }
    }
  });
}
