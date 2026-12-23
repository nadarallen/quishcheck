import 'dart:convert';
import 'dart:io';

import 'package:quish_engine/src/psl.dart';
import 'package:test/test.dart';

import '../tool/gen_data.dart';

void main() {
  final packageRoot = Directory('data').existsSync()
      ? '.'
      : 'packages/quish_engine';

  test('generated data is in sync with data/', () {
    final expected = generateDataFiles(packageRoot);
    for (final entry in expected.entries) {
      final file = File('$packageRoot/lib/src/data/${entry.key}');
      expect(file.existsSync(), isTrue, reason: 'Missing ${file.path}');
      expect(
        file.readAsStringSync(),
        entry.value,
        reason: 'Out of sync: ${file.path}. Run `dart run tool/gen_data.dart`.',
      );
    }
  });

  test('brands have unique ids and non-empty officialDomains', () {
    final raw = File('$packageRoot/data/brands.json').readAsStringSync();
    final brands = (jsonDecode(raw) as List<Object?>)
        .cast<Map<String, Object?>>();
    expect(brands.length, greaterThanOrEqualTo(60));

    final seenIds = <String>{};
    for (final brand in brands) {
      final id = brand['id'] as String?;
      final name = brand['name'] as String?;
      final keywords = (brand['keywords'] as List<Object?>?)?.cast<String>();
      final domains = (brand['officialDomains'] as List<Object?>?)
          ?.cast<String>();
      final upiTokens = (brand['upiTokens'] as List<Object?>?)?.cast<String>();
      expect(id, isNotNull);
      expect(id, isNotEmpty);
      expect(seenIds.add(id!), isTrue, reason: 'Duplicate brand id: $id');
      expect(name, isNotNull);
      expect(name, isNotEmpty);
      expect(keywords, isNotNull, reason: 'Missing keywords for $id');
      expect(keywords, isNotEmpty, reason: 'Empty keywords for $id');
      expect(keywords, everyElement(isNotEmpty));
      expect(domains, isNotNull);
      expect(domains, isNotEmpty, reason: 'Empty officialDomains for $id');
      expect(upiTokens, isNotNull, reason: 'Missing upiTokens for $id');
      final names = (brand['names'] as List<Object?>?)?.cast<String>() ?? [];
      for (final n in names) {
        expect(n.trim(), n, reason: 'Untrimmed name for $id');
        expect(n, isNotEmpty);
        expect(n, isNot(matches(RegExp(r'[,\t\n]'))), reason: id);
      }
    }
  });

  test('every official domain is a registrable domain per PSL', () {
    final raw = File('$packageRoot/data/brands.json').readAsStringSync();
    final brands = (jsonDecode(raw) as List<Object?>)
        .cast<Map<String, Object?>>();

    for (final brand in brands) {
      final id = brand['id'] as String;
      final domains = (brand['officialDomains'] as List<Object?>)
          .cast<String>();
      for (final domain in domains) {
        expect(
          Psl.registrableDomain(domain),
          domain,
          reason: '$domain (for brand $id) is not a registrable domain',
        );
      }
    }
  });
}
