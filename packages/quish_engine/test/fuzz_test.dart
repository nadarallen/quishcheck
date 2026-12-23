import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:quish_engine/quish_engine.dart';
import 'package:test/test.dart';

void main() {
  test('fuzz: 20k inputs never throw and are deterministic', () {
    const engine = QuishEngine();
    final rng = Random(42);
    final packageRoot = Directory('test/corpus').existsSync()
        ? '.'
        : 'packages/quish_engine';
    final corpusLines = <String>[
      for (final name in const ['url.jsonl', 'upi.jsonl', 'payloads.jsonl'])
        ...File('$packageRoot/test/corpus/$name')
            .readAsLinesSync()
            .where((l) => l.trim().isNotEmpty)
            .map(
              (l) => (jsonDecode(l) as Map<String, Object?>)['input'] as String,
            ),
      ..._intentSeeds,
    ];

    for (final seed in _intentSeeds) {
      expect(() => engine.analyze(seed), returnsNormally, reason: seed);
    }

    for (var i = 0; i < 20000; i++) {
      final String input;
      if (i % 3 == 0) {
        input = _randomUnicode(rng);
      } else {
        final base = corpusLines[rng.nextInt(corpusLines.length)];
        input = _mutate(rng, base);
      }

      final r1 = engine.analyze(input);
      final r2 = engine.analyze(input);

      expect(r1, equals(r2), reason: 'Non-deterministic at iteration $i');
      expect(r1.score, inInclusiveRange(0, 100));

      final encoded = jsonEncode(r1.toJson());
      final decoded = CheckReport.fromJson(
        jsonDecode(encoded) as Map<String, Object?>,
      );
      expect(decoded, equals(r1));
    }
  });
}

const _intentSeeds = <String>[
  'intent://x#Intent;end',
  'intent:#Intent;end',
  'INTENT://pay#INTENT;END',
  'intent://x#Intent;ending',
  'intent://x#Intent;end;scheme=upi',
  'intent://x#Intent;;end',
  'intent://x#Intent;',
  'intent://x#Intent',
  'intent:#Intent;scheme=;package=;end',
  'intent://x;end#Intent;',
];

String _randomUnicode(Random rng) {
  final len = rng.nextInt(160);
  final units = <int>[];
  for (var i = 0; i < len; i++) {
    switch (rng.nextInt(5)) {
      case 0:
        units.add(rng.nextInt(128));
      case 1:
        // Valid BMP non-surrogate
        var cp = rng.nextInt(0xD800);
        if (cp == 0) cp = 0x20;
        units.add(cp);
      case 2:
        units.add(0x0400 + rng.nextInt(0x100)); // Cyrillic
      case 3:
        const specials = ['/', '\\', '@', ':', '?', '#', '%', '.', '-', '='];
        units.add(specials[rng.nextInt(specials.length)].codeUnitAt(0));
      default:
        units.add(0x202A + rng.nextInt(5)); // Bidi overrides
    }
  }
  return String.fromCharCodes(units);
}

String _mutate(Random rng, String s) {
  if (s.isEmpty) return 'a';
  final units = s.codeUnits.toList();
  final ops = 1 + rng.nextInt(3);
  for (var k = 0; k < ops && units.isNotEmpty; k++) {
    final op = rng.nextInt(5);
    final pos = rng.nextInt(units.length);
    switch (op) {
      case 0: // insert
        const chars = 'abcdefghijklmnopqrstuvwxyz0123456789./:@?%\\-';
        units.insert(pos, chars.codeUnitAt(rng.nextInt(chars.length)));
      case 1: // delete
        if (units.length > 1) units.removeAt(pos);
      case 2: // swap
        if (pos + 1 < units.length) {
          final tmp = units[pos];
          units[pos] = units[pos + 1];
          units[pos + 1] = tmp;
        }
      case 3: // case-flip ASCII
        final c = units[pos];
        if (c >= 0x41 && c <= 0x5A) {
          units[pos] = c + 32;
        } else if (c >= 0x61 && c <= 0x7A) {
          units[pos] = c - 32;
        }
      case 4: // percent-encode byte
        final hex = (units[pos] & 0xFF)
            .toRadixString(16)
            .toUpperCase()
            .padLeft(2, '0');
        units.replaceRange(pos, pos + 1, '%$hex'.codeUnits);
    }
  }
  return String.fromCharCodes(units);
}
