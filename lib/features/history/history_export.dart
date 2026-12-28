import 'dart:convert';
import 'dart:typed_data';

import 'package:quish_engine/quish_engine.dart' as engine;

import '../../data/repositories/history_repository.dart';

/// Builds the contract v1 export filename in UTC: `quishcheck-history-<yyyyMMdd-HHmm>.json`.
String exportFilename(DateTime now) {
  final utc = now.toUtc();
  final y = utc.year.toString().padLeft(4, '0');
  final m = utc.month.toString().padLeft(2, '0');
  final d = utc.day.toString().padLeft(2, '0');
  final hh = utc.hour.toString().padLeft(2, '0');
  final mm = utc.minute.toString().padLeft(2, '0');
  return 'quishcheck-history-$y$m$d-$hh$mm.json';
}

/// Builds the contract v1 JSON map for [entries] (API_CONTRACTS §4).
Map<String, Object?> buildHistoryExportJson({
  required List<HistoryEntry> entries,
  required DateTime exportedAtUtc,
}) {
  return {
    'format': 'quishcheck-history',
    'version': 1,
    'exportedAt': exportedAtUtc.toUtc().toIso8601String(),
    'engineVersion': engine.engineVersion,
    'rulesetVersion': engine.rulesetVersion,
    'entries': [
      for (final entry in entries)
        {
          'createdAt': DateTime.fromMillisecondsSinceEpoch(
            entry.createdAtMs,
            isUtc: true,
          ).toIso8601String(),
          'source': entry.source,
          'report': entry.report.toJson(),
          'expansion': _decodeExpansion(entry.expansionJson),
        },
    ],
  };
}

/// Encodes [entries] as UTF-8 JSON bytes matching contract v1.
Uint8List encodeHistoryExportBytes({
  required List<HistoryEntry> entries,
  required DateTime exportedAtUtc,
}) {
  final map = buildHistoryExportJson(
    entries: entries,
    exportedAtUtc: exportedAtUtc,
  );
  return Uint8List.fromList(utf8.encode(jsonEncode(map)));
}

Object? _decodeExpansion(String? raw) {
  if (raw == null) return null;
  try {
    return jsonDecode(raw);
  } on FormatException {
    return null;
  }
}
