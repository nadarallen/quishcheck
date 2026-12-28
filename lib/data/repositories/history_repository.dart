import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:quish_engine/quish_engine.dart';

import '../db/app_database.dart';
import 'settings_repository.dart';

/// A persisted check entry with its decoded [CheckReport].
class HistoryEntry {
  const HistoryEntry({
    required this.id,
    required this.createdAtMs,
    required this.source,
    required this.report,
    this.expansionJson,
  });

  final int id;
  final int createdAtMs;
  final String source;
  final CheckReport report;
  final String? expansionJson;
}

/// Persisted check history operations.
class HistoryRepository {
  HistoryRepository(this._db);

  final AppDatabase _db;

  static const int maxRawInputLength = 4096;

  /// Saves [report] if `history_enabled` is true; returns null otherwise.
  Future<int?> save({
    required CheckReport report,
    required String source,
    required int createdAtMs,
    String? expansionJson,
  }) {
    return _db.transaction(() async {
      final setting =
          await (_db.select(_db.settings)
                ..where((t) => t.key.equals(SettingKeys.historyEnabled)))
              .getSingleOrNull();
      if (setting?.value == 'false') {
        return null;
      }

      final rawInput = report.input.length > maxRawInputLength
          ? report.input.substring(0, maxRawInputLength)
          : report.input;

      // Store the full CheckReport JSON in findings_json because findings alone
      // cannot reconstruct registrableDomain, upi, or schema in byId.
      final reportJson = jsonEncode(report.toJson());

      return _db
          .into(_db.checks)
          .insert(
            ChecksCompanion.insert(
              createdAtMs: createdAtMs,
              source: source,
              rawInput: rawInput,
              payloadKind: report.kind.name,
              displayTarget: Value(report.displayTarget),
              score: report.score,
              verdict: report.verdict.name,
              findingsJson: reportJson,
              engineVersion: report.engineVersion,
              rulesetVersion: report.rulesetVersion,
              expansionJson: Value(expansionJson),
            ),
          );
    });
  }

  /// Watches history entries matching [query] on displayTarget or rawInput.
  Stream<List<HistoryEntry>> watchAll({String query = ''}) {
    final needle = query.trim().toLowerCase();
    final stmt = _db.select(_db.checks)
      ..orderBy([
        (t) => OrderingTerm(expression: t.createdAtMs, mode: OrderingMode.desc),
        (t) => OrderingTerm(expression: t.id, mode: OrderingMode.desc),
      ]);

    return stmt.watch().map((rows) {
      final entries = <HistoryEntry>[];
      for (final row in rows) {
        if (needle.isNotEmpty) {
          final target = row.displayTarget?.toLowerCase() ?? '';
          final raw = row.rawInput.toLowerCase();
          if (!target.contains(needle) && !raw.contains(needle)) {
            continue;
          }
        }
        final entry = _tryDecodeRow(row);
        if (entry != null) {
          entries.add(entry);
        }
      }
      return entries;
    });
  }

  /// Returns the entry for [id], or null if missing or damaged.
  Future<HistoryEntry?> byId(int id) async {
    final row = await (_db.select(
      _db.checks,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null) return null;
    return _tryDecodeRow(row);
  }

  /// Updates [expansionJson] for an existing entry [id] if history is enabled.
  Future<void> updateExpansionJson(int id, String expansionJson) async {
    await _db.transaction(() async {
      final setting =
          await (_db.select(_db.settings)
                ..where((t) => t.key.equals(SettingKeys.historyEnabled)))
              .getSingleOrNull();
      if (setting?.value == 'false') {
        return;
      }
      await (_db.update(_db.checks)..where((t) => t.id.equals(id))).write(
        ChecksCompanion(expansionJson: Value(expansionJson)),
      );
    });
  }

  /// Deletes a single entry by [id].
  Future<int> delete(int id) {
    return (_db.delete(_db.checks)..where((t) => t.id.equals(id))).go();
  }

  /// Deletes all history entries.
  Future<int> deleteAll() {
    return _db.delete(_db.checks).go();
  }

  /// Deletes entries older than [days] relative to [nowMs].
  ///
  /// When [days] is 0 (or negative), keeps everything.
  Future<int> pruneOlderThan(int days, int nowMs) async {
    if (days <= 0) return 0;
    final cutoffMs = nowMs - days * Duration.millisecondsPerDay;
    return (_db.delete(
      _db.checks,
    )..where((t) => t.createdAtMs.isSmallerThanValue(cutoffMs))).go();
  }

  static HistoryEntry? _tryDecodeRow(Check row) {
    try {
      final decoded = jsonDecode(row.findingsJson);
      if (decoded is! Map<String, Object?>) return null;
      final report = CheckReport.fromJson(decoded);
      return HistoryEntry(
        id: row.id,
        createdAtMs: row.createdAtMs,
        source: row.source,
        report: report,
        expansionJson: row.expansionJson,
      );
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }
}
