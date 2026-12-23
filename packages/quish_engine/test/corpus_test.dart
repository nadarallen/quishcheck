import 'dart:convert';
import 'dart:io';

import 'package:quish_engine/quish_engine.dart';
import 'package:quish_engine/src/rules/catalog.dart';
import 'package:test/test.dart';

void main() {
  const engine = QuishEngine();
  final packageRoot = Directory('test/corpus').existsSync()
      ? '.'
      : 'packages/quish_engine';

  List<Map<String, Object?>> loadCorpusFile(String name) {
    final file = File('$packageRoot/test/corpus/$name');
    final lines = file
        .readAsLinesSync()
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    return lines
        .map((l) => jsonDecode(l) as Map<String, Object?>)
        .toList(growable: false);
  }

  List<Map<String, Object?>> loadAllCorpus() => [
    ...loadCorpusFile('url.jsonl'),
    ...loadCorpusFile('upi.jsonl'),
    ...loadCorpusFile('payloads.jsonl'),
  ];

  test('corpus: every case matches', () {
    final cases = loadAllCorpus();
    final upiCases = loadCorpusFile('upi.jsonl');
    final payloadCases = loadCorpusFile('payloads.jsonl');
    final nonUrlNonUpi = payloadCases.where((c) {
      final k = c['kind'] as String;
      return k != 'url' && k != 'upi';
    }).length;

    expect(cases.length, greaterThanOrEqualTo(150));
    expect(upiCases.length, greaterThanOrEqualTo(30));
    expect(nonUrlNonUpi, greaterThanOrEqualTo(10));

    for (final c in cases) {
      final id = c['id'] as String;
      final input = c['input'] as String;
      final expectedKind = c['kind'] as String;
      final expectedVerdict = c['verdict'] as String;
      final mustInclude = (c['mustInclude'] as List<Object?>).cast<String>();
      final mustExclude = (c['mustExclude'] as List<Object?>).cast<String>();

      final report = engine.analyze(input);
      final actualIds = report.findings.map((f) => f.ruleId).toSet();

      expect(report.kind.name, expectedKind, reason: '$id kind');
      expect(
        report.verdict.name,
        expectedVerdict,
        reason: '$id verdict ($actualIds)',
      );
      for (final req in mustInclude) {
        expect(actualIds, contains(req), reason: '$id missing $req');
      }
      for (final excl in mustExclude) {
        expect(
          actualIds,
          isNot(contains(excl)),
          reason: '$id unexpected $excl',
        );
      }
    }
  });

  test('corpus: every rule id has coverage', () {
    final cases = loadAllCorpus();
    // LIST-DENY / LIST-ALLOW require non-empty UserLists and are covered in lists_test.dart.
    final ruleIds = ruleCatalog.keys
        .where((id) => !id.startsWith('LIST-'))
        .toList();
    expect(ruleIds, isNotEmpty);

    final posCounts = <String, int>{for (final id in ruleIds) id: 0};
    final negCounts = <String, int>{for (final id in ruleIds) id: 0};

    for (final c in cases) {
      final mustInclude = (c['mustInclude'] as List<Object?>).cast<String>();
      final mustExclude = (c['mustExclude'] as List<Object?>).cast<String>();
      for (final id in mustInclude) {
        if (posCounts.containsKey(id)) {
          posCounts[id] = posCounts[id]! + 1;
        }
      }
      for (final id in mustExclude) {
        if (negCounts.containsKey(id)) {
          negCounts[id] = negCounts[id]! + 1;
        }
      }
    }

    for (final id in ruleIds) {
      expect(
        posCounts[id],
        greaterThanOrEqualTo(2),
        reason: '$id needs >= 2 positive corpus cases',
      );
      expect(
        negCounts[id],
        greaterThanOrEqualTo(1),
        reason: '$id needs >= 1 negative corpus case',
      );
    }
  });
}
