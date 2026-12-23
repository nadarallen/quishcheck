import 'dart:convert';
import 'dart:io';

import 'package:quish_engine/src/idna/idna.dart';

const String _generatedHeader =
    '// GENERATED FILE - DO NOT EDIT. Run `dart run tool/gen_data.dart` to regenerate.\n';

void main(List<String> args) {
  final packageRoot = _findPackageRoot();
  final outputs = generateDataFiles(packageRoot);
  final outDir = Directory('$packageRoot/lib/src/data');
  if (!outDir.existsSync()) {
    outDir.createSync(recursive: true);
  }
  for (final entry in outputs.entries) {
    final file = File('${outDir.path}/${entry.key}');
    file.writeAsStringSync(entry.value);
  }
  stdout.writeln('Generated ${outputs.length} data files in ${outDir.path}');
}

String _findPackageRoot() {
  if (File('data/public_suffix_list.dat').existsSync()) {
    return '.';
  }
  if (File('packages/quish_engine/data/public_suffix_list.dat').existsSync()) {
    return 'packages/quish_engine';
  }
  throw StateError('Could not locate packages/quish_engine root directory.');
}

Map<String, String> generateDataFiles(String packageRoot) {
  final dataDir = '$packageRoot/data';
  return <String, String>{
    'psl_data.g.dart': _generatePsl('$dataDir/public_suffix_list.dat'),
    'brands_data.g.dart': _generateBrands('$dataDir/brands.json'),
    'shorteners_data.g.dart': _generateLineSet(
      '$dataDir/shorteners.txt',
      'shortenersData',
    ),
    'risky_tlds_data.g.dart': _generateLineSet(
      '$dataDir/risky_tlds.txt',
      'riskyTldsData',
    ),
    'upi_handles_data.g.dart': _generateLineSet(
      '$dataDir/upi_handles.txt',
      'upiHandlesData',
    ),
    'lure_keywords_data.g.dart': _generateLures('$dataDir/lure_keywords.json'),
    'confusables_data.g.dart': _generateConfusables(
      '$dataDir/confusables_subset.txt',
    ),
  };
}

String _generatePsl(String path) {
  final lines = File(path).readAsLinesSync();
  var inIcann = false;
  final exact = <String>[];
  final wildcards = <String>[];
  final exceptions = <String>[];

  for (final raw in lines) {
    final line = raw.trim();
    if (line.contains('===BEGIN ICANN DOMAINS===')) {
      inIcann = true;
      continue;
    }
    if (line.contains('===END ICANN DOMAINS===')) {
      inIcann = false;
      continue;
    }
    if (!inIcann || line.isEmpty || line.startsWith('//')) {
      continue;
    }

    if (line.startsWith('!')) {
      exceptions.add(Idna.toAscii(line.substring(1)));
    } else if (line.startsWith('*.')) {
      wildcards.add(Idna.toAscii(line.substring(2)));
    } else {
      exact.add(Idna.toAscii(line));
    }
  }

  return '$_generatedHeader\n'
      '${_multiLineConst('pslExactRulesData', exact)}\n'
      '${_multiLineConst('pslWildcardRulesData', wildcards)}\n'
      '${_multiLineConst('pslExceptionRulesData', exceptions)}';
}

String _generateBrands(String path) {
  final decoded = jsonDecode(File(path).readAsStringSync()) as List<Object?>;
  final rows = <String>[];
  for (final item in decoded) {
    final map = item as Map<String, Object?>;
    final id = map['id'] as String;
    final name = map['name'] as String;
    final domains = (map['officialDomains'] as List<Object?>)
        .cast<String>()
        .map(Idna.toAscii)
        .join(',');
    final keywords = (map['keywords'] as List<Object?>)
        .cast<String>()
        .map(Idna.asciiLower)
        .join(',');
    final upiTokens = (map['upiTokens'] as List<Object?>)
        .cast<String>()
        .map(Idna.asciiLower)
        .join(',');
    final names = ((map['names'] as List<Object?>?) ?? const [])
        .cast<String>()
        .map(Idna.asciiLower)
        .join(',');
    rows.add('$id\t$name\t$domains\t$keywords\t$upiTokens\t$names');
  }
  return '$_generatedHeader\n${_multiLineConst('brandsData', rows)}';
}

String _generateLineSet(String path, String constName) {
  final lines = File(path).readAsLinesSync();
  final items = <String>[];
  for (final raw in lines) {
    final line = raw.trim();
    if (line.isEmpty || line.startsWith('#')) continue;
    items.add(Idna.asciiLower(line));
  }
  return '$_generatedHeader\n${_multiLineConst(constName, items)}';
}

String _generateLures(String path) {
  final decoded =
      jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>;
  final urlLures = (decoded['url'] as List<Object?>)
      .cast<String>()
      .map(Idna.asciiLower)
      .toList();
  final upiLures = (decoded['upi'] as List<Object?>)
      .cast<String>()
      .map(Idna.asciiLower)
      .toList();
  return '$_generatedHeader\n'
      '${_multiLineConst('urlLureKeywordsData', urlLures)}\n'
      '${_multiLineConst('upiLureKeywordsData', upiLures)}';
}

String _generateConfusables(String path) {
  final lines = File(path).readAsLinesSync();
  final rows = <String>[];
  for (final raw in lines) {
    final line = raw.trim();
    if (line.isEmpty || line.startsWith('#')) continue;
    final parts = line.split(';');
    if (parts.length < 2) continue;
    final srcHex = parts[0].trim();
    final targetCodes = parts[1]
        .trim()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .map((hex) => int.parse(hex, radix: 16));
    final target = String.fromCharCodes(targetCodes);
    rows.add('$srcHex\t$target');
  }
  return '$_generatedHeader\n${_multiLineConst('confusablesData', rows)}';
}

String _multiLineConst(String name, List<String> lines) {
  final body = lines.join('\n');
  if (body.contains("'''")) {
    throw StateError("Generated constant $name contains '''");
  }
  return "const String $name = r'''\n$body\n''';\n";
}
