import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String _stripComments(String source) {
  final withoutBlock = source.replaceAll(RegExp(r'/\*[\s\S]*?\*/'), ' ');
  return withoutBlock.replaceAll(RegExp(r'//.*'), '');
}

List<String> _extractDirectiveUris(String cleanSource) {
  final uris = <String>[];
  final directivePattern = RegExp(
    r'''(?:^|\s)(?:import|export)\s+[^;]*;''',
    multiLine: true,
  );
  final stringPattern = RegExp(r'''['"]([^'"]+)['"]''');

  for (final match in directivePattern.allMatches(cleanSource)) {
    final directive = match.group(0)!;
    for (final strMatch in stringPattern.allMatches(directive)) {
      uris.add(strMatch.group(1)!);
    }
  }
  return uris;
}

List<String> scanDartSource(String relativePath, String source) {
  final normalized = relativePath.replaceAll(r'\', '/');
  final clean = _stripComments(source);
  final uris = _extractDirectiveUris(clean);
  final violations = <String>[];

  final isEngineLib = normalized.startsWith('packages/quish_engine/lib/');
  final isAppLib = normalized.startsWith('lib/');

  if (isEngineLib) {
    const allowedDart = {
      'dart:core',
      'dart:collection',
      'dart:convert',
      'dart:math',
      'dart:typed_data',
    };
    for (final uri in uris) {
      if (uri.startsWith('dart:') && !allowedDart.contains(uri)) {
        violations.add('$normalized: disallowed dart import $uri');
      }
      if (uri.startsWith('package:') &&
          !uri.startsWith('package:quish_engine/')) {
        violations.add('$normalized: disallowed package import $uri');
      }
    }
  }

  if (isAppLib) {
    final allowsDartIo =
        normalized.startsWith('lib/net/') ||
        normalized.startsWith('lib/data/db/') ||
        normalized.startsWith('lib/platform/');
    final isNet = normalized.startsWith('lib/net/');
    final isExpand = normalized.startsWith('lib/features/expand/');

    for (final uri in uris) {
      if (uri == 'dart:io' && !allowsDartIo) {
        violations.add('$normalized: dart:io not allowed here');
      }
      const bannedPackages = ['http', 'dio'];
      if (bannedPackages.any(
        (name) => uri == 'package:$name' || uri.startsWith('package:$name/'),
      )) {
        violations.add('$normalized: banned package $uri');
      }
      if ((uri.startsWith('package:quishcheck/net/') ||
              uri.contains('/net/')) &&
          !isExpand &&
          !isNet) {
        violations.add('$normalized: lib/net/ imported outside expand: $uri');
      }
    }

    if (!isNet &&
        RegExp(
          r'\b(HttpClient|Socket|SecureSocket|RawSocket|InternetAddress)\b',
        ).hasMatch(clean)) {
      violations.add(
        '$normalized: network socket/client symbol outside lib/net/',
      );
    }

    final isConsentAllowed =
        normalized == 'lib/features/expand/confirm_expand_dialog.dart' ||
        normalized == 'lib/features/expand/models.dart';
    if (!isConsentAllowed && RegExp(r'\bConsentToken\s*\(').hasMatch(clean)) {
      violations.add(
        '$normalized: ConsentToken( only allowed in ConfirmExpandDialog',
      );
    }
  }

  if ((isAppLib || isEngineLib) &&
      RegExp(r'\b(print|debugPrint)\s*\(').hasMatch(clean)) {
    violations.add('$normalized: banned print/debugPrint call');
  }

  return violations;
}

List<File> _dartFilesIn(String dirPath) {
  final dir = Directory(dirPath);
  if (!dir.existsSync()) return const [];
  return dir
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .toList();
}

void main() {
  test(
    'scanner catches bad imports, exports, symbols, and ignores comments',
    () {
      expect(
        scanDartSource(
          'packages/quish_engine/lib/bad.dart',
          "import 'dart:io';",
        ),
        isNotEmpty,
      );
      expect(
        scanDartSource(
          'lib/features/home/bad.dart',
          'import "dart:core" if (dart.library.io) "dart:io";',
        ),
        isNotEmpty,
      );
      for (final name in ['http', 'dio']) {
        expect(
          scanDartSource(
            'lib/features/home/bad.dart',
            "export 'package:$name/$name.dart';",
          ),
          isNotEmpty,
        );
      }
      expect(
        scanDartSource(
          'lib/features/home/bad.dart',
          "import 'package:quishcheck/net/client.dart';",
        ),
        isNotEmpty,
      );
      expect(
        scanDartSource(
          'lib/features/home/bad.dart',
          'void f() { final c = HttpClient(); print(c); }',
        ),
        isNotEmpty,
      );
      expect(
        scanDartSource(
          'lib/features/home/ok.dart',
          "// import 'dart:io';\n/* print('hi'); */\nimport 'package:flutter/material.dart';",
        ),
        isEmpty,
      );
    },
  );

  test('lib/ and packages/quish_engine/lib/ obey ARCHITECTURE §3', () {
    final appFiles = _dartFilesIn('lib');
    final engineFiles = _dartFilesIn('packages/quish_engine/lib');

    expect(appFiles, isNotEmpty, reason: 'lib/ must contain Dart files');
    expect(
      engineFiles,
      isNotEmpty,
      reason: 'packages/quish_engine/lib/ must contain Dart files',
    );

    final violations = <String>[];
    for (final file in [...appFiles, ...engineFiles]) {
      violations.addAll(scanDartSource(file.path, file.readAsStringSync()));
    }

    expect(violations, isEmpty);
  });
}
