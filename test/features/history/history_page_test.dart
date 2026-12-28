import 'dart:convert';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quish_engine/quish_engine.dart' as engine;
import 'package:quish_engine/quish_engine.dart';
import 'package:quishcheck/data/db/app_database.dart';
import 'package:quishcheck/data/providers.dart';
import 'package:quishcheck/data/repositories/history_repository.dart';
import 'package:quishcheck/features/history/history_export.dart';
import 'package:quishcheck/features/history/history_page.dart';
import 'package:quishcheck/l10n/messages.dart';
import 'package:quishcheck/platform/exporter.dart';

import 'pump_until.dart';

class _FakeExporter implements Exporter {
  String? lastFilename;
  Uint8List? lastBytes;
  int callCount = 0;

  @override
  Future<void> exportHistory({
    required String filename,
    required Uint8List bytes,
  }) async {
    callCount++;
    lastFilename = filename;
    lastBytes = bytes;
  }
}

AppDatabase _inMemoryDb() {
  return AppDatabase(
    DatabaseConnection(
      NativeDatabase.memory(),
      closeStreamsSynchronously: true,
    ),
  );
}

CheckReport _makeReport(String url, {String domain = 'example.com'}) {
  return CheckReport(
    input: url,
    kind: PayloadKind.url,
    displayTarget: domain,
    registrableDomain: domain,
    score: 0,
    verdict: Verdict.noFlags,
    findings: const [],
    engineVersion: '1.0.0',
    rulesetVersion: '2026.12.0',
  );
}

Widget _wrapHistory({required AppDatabase db, Exporter? exporter}) {
  return ProviderScope(
    overrides: [
      appDatabaseProvider.overrideWithValue(db),
      if (exporter != null) exporterProvider.overrideWithValue(exporter),
    ],
    child: const MaterialApp(home: HistoryPage()),
  );
}

void main() {
  testWidgets('history lists newest first', (WidgetTester tester) async {
    final db = _inMemoryDb();
    addTearDown(db.close);
    final repo = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(repo.dispose);

    await repo
        .read(historyRepositoryProvider)
        .save(
          report: _makeReport('https://older.example', domain: 'older.example'),
          source: 'paste',
          createdAtMs: 1000,
        );
    await repo
        .read(historyRepositoryProvider)
        .save(
          report: _makeReport('https://newer.example', domain: 'newer.example'),
          source: 'scan',
          createdAtMs: 2000,
        );

    await tester.pumpWidget(_wrapHistory(db: db));
    await tester.pumpAndSettle();

    final olderOffset = tester.getTopLeft(find.text('older.example'));
    final newerOffset = tester.getTopLeft(find.text('newer.example'));
    expect(newerOffset.dy, lessThan(olderOffset.dy));
  });

  testWidgets('search filters', (WidgetTester tester) async {
    final db = _inMemoryDb();
    addTearDown(db.close);
    final container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);

    await container
        .read(historyRepositoryProvider)
        .save(
          report: _makeReport('https://alpha.example', domain: 'alpha.example'),
          source: 'paste',
          createdAtMs: 1000,
        );
    await container
        .read(historyRepositoryProvider)
        .save(
          report: _makeReport('https://beta.example', domain: 'beta.example'),
          source: 'paste',
          createdAtMs: 2000,
        );

    await tester.pumpWidget(_wrapHistory(db: db));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'alpha');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(find.text('alpha.example'), findsOneWidget);
    expect(find.text('beta.example'), findsNothing);
  });

  testWidgets('delete all asks confirmation', (WidgetTester tester) async {
    final db = _inMemoryDb();
    addTearDown(db.close);
    final container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);

    await container
        .read(historyRepositoryProvider)
        .save(
          report: _makeReport('https://one.example', domain: 'one.example'),
          source: 'paste',
          createdAtMs: 1000,
        );

    await tester.pumpWidget(_wrapHistory(db: db));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Delete all'));
    await tester.pumpAndSettle();

    expect(find.text('Delete all history?'), findsOneWidget);
    expect(
      find.text('This will permanently delete all 1 entry.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('one.example'), findsOneWidget);
  });

  testWidgets('export shows warning first', (WidgetTester tester) async {
    final db = _inMemoryDb();
    addTearDown(db.close);
    final exporter = _FakeExporter();
    final container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);

    await container
        .read(historyRepositoryProvider)
        .save(
          report: _makeReport('https://one.example', domain: 'one.example'),
          source: 'paste',
          createdAtMs: 1000,
        );

    await tester.pumpWidget(_wrapHistory(db: db, exporter: exporter));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Export history'));
    await tester.pumpAndSettle();

    expect(find.text('Export history?'), findsOneWidget);
    expect(exporter.callCount, 0);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(exporter.callCount, 0);
  });

  testWidgets('export json matches contract v1', (WidgetTester tester) async {
    final db = _inMemoryDb();
    addTearDown(db.close);
    final exporter = _FakeExporter();
    final container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);

    await container
        .read(historyRepositoryProvider)
        .save(
          report: _makeReport('https://one.example', domain: 'one.example'),
          source: 'paste',
          createdAtMs: DateTime.utc(2026, 12, 16, 10, 0).millisecondsSinceEpoch,
        );

    await tester.pumpWidget(_wrapHistory(db: db, exporter: exporter));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Export history'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Export'));
    await pumpUntil(tester, () => exporter.callCount == 1);
    await tester.pumpAndSettle();

    expect(exporter.callCount, 1);
    expect(
      exporter.lastFilename,
      matches(RegExp(r'^quishcheck-history-\d{8}-\d{4}\.json$')),
    );

    final decoded =
        jsonDecode(utf8.decode(exporter.lastBytes!)) as Map<String, dynamic>;
    expect(decoded['format'], 'quishcheck-history');
    expect(decoded['version'], 1);
    expect(decoded['exportedAt'], endsWith('Z'));
    expect(decoded['engineVersion'], '1.0.0');
    expect(decoded['rulesetVersion'], '2026.12.0');

    final entries = decoded['entries'] as List<dynamic>;
    expect(entries, hasLength(1));
    final first = entries.first as Map<String, dynamic>;
    expect(first['createdAt'], '2026-12-16T10:00:00.000Z');
    expect(first['source'], 'paste');
    expect(first['expansion'], isNull);
    expect(
      (first['report'] as Map<String, dynamic>)['input'],
      'https://one.example',
    );
  });

  test('buildHistoryExportJson uses engine constants with older entry', () {
    final oldReport = CheckReport(
      input: 'https://old.example',
      kind: PayloadKind.url,
      displayTarget: 'old.example',
      registrableDomain: 'old.example',
      score: 0,
      verdict: Verdict.noFlags,
      findings: const [],
      engineVersion: '0.9.0',
      rulesetVersion: '2026.01.0',
    );
    final entry = HistoryEntry(
      id: 1,
      createdAtMs: DateTime.utc(2026, 1, 1, 12, 0).millisecondsSinceEpoch,
      source: 'paste',
      report: oldReport,
    );

    final json = buildHistoryExportJson(
      entries: [entry],
      exportedAtUtc: DateTime.utc(2026, 12, 16, 10, 0),
    );

    expect(json['engineVersion'], engine.engineVersion);
    expect(json['rulesetVersion'], engine.rulesetVersion);
    final entries = json['entries'] as List<dynamic>;
    final report =
        (entries.first as Map<String, dynamic>)['report']
            as Map<String, dynamic>;
    expect(report['engineVersion'], '0.9.0');
    expect(report['rulesetVersion'], '2026.01.0');
  });

  test('buildHistoryExportJson uses engine constants with empty history', () {
    final json = buildHistoryExportJson(
      entries: const [],
      exportedAtUtc: DateTime.utc(2026, 12, 16, 10, 0),
    );

    expect(json['engineVersion'], engine.engineVersion);
    expect(json['rulesetVersion'], engine.rulesetVersion);
    expect(json['entries'], isEmpty);
  });

  test('buildHistoryExportJson decodes valid expansionJson', () {
    final report = QuishEngine().analyze('https://example.com');
    final entry = HistoryEntry(
      id: 1,
      createdAtMs: DateTime.utc(2026, 1, 1, 12, 0).millisecondsSinceEpoch,
      source: 'paste',
      report: report,
      expansionJson: '{"stop":"completed","hops":[]}',
    );

    final json = buildHistoryExportJson(
      entries: [entry],
      exportedAtUtc: DateTime.utc(2026, 12, 16, 10, 0),
    );

    final entries = json['entries'] as List<Object?>;
    final exported = entries.first as Map<String, Object?>;
    expect(exported['expansion'], {'stop': 'completed', 'hops': <Object?>[]});
  });

  test(
    'buildHistoryExportJson writes null for missing or invalid expansionJson',
    () {
      final report = QuishEngine().analyze('https://example.com');
      final missing = HistoryEntry(
        id: 1,
        createdAtMs: DateTime.utc(2026, 1, 1, 12, 0).millisecondsSinceEpoch,
        source: 'paste',
        report: report,
      );
      final invalid = HistoryEntry(
        id: 2,
        createdAtMs: DateTime.utc(2026, 1, 1, 12, 0).millisecondsSinceEpoch,
        source: 'paste',
        report: report,
        expansionJson: '{not-valid-json',
      );

      final json = buildHistoryExportJson(
        entries: [missing, invalid],
        exportedAtUtc: DateTime.utc(2026, 12, 16, 10, 0),
      );

      final entries = json['entries'] as List<Object?>;
      expect((entries[0] as Map<String, Object?>)['expansion'], isNull);
      expect((entries[1] as Map<String, Object?>)['expansion'], isNull);
    },
  );

  testWidgets('delete with undo restores the same time and content', (
    WidgetTester tester,
  ) async {
    final db = _inMemoryDb();
    addTearDown(db.close);
    final container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);

    const originalTimeMs = 1765879200000;
    await container
        .read(historyRepositoryProvider)
        .save(
          report: _makeReport('https://undo.example', domain: 'undo.example'),
          source: 'paste',
          createdAtMs: originalTimeMs,
        );

    await tester.pumpWidget(_wrapHistory(db: db, exporter: _FakeExporter()));
    await tester.pumpAndSettle();

    await tester.drag(find.text('undo.example'), const Offset(-500, 0));
    await pumpUntil(
      tester,
      () =>
          find.text('undo.example').evaluate().isEmpty &&
          find.text('Undo').evaluate().isNotEmpty,
    );

    expect(find.text('undo.example'), findsNothing);
    final afterDelete = await tester.runAsync(
      () => container.read(historyRepositoryProvider).watchAll().first,
    );
    expect(afterDelete, isEmpty);

    await tester.pumpAndSettle();
    await tester.tap(find.text('Undo'));
    await pumpUntil(
      tester,
      () => find.text('undo.example').evaluate().isNotEmpty,
    );

    expect(find.text('undo.example'), findsOneWidget);
    final restored = await tester.runAsync(
      () => container.read(historyRepositoryProvider).watchAll().first,
    );
    expect(restored, hasLength(1));
    expect(restored!.first.createdAtMs, originalTimeMs);
    expect(restored.first.report.input, 'https://undo.example');
  });

  testWidgets('undo shows error when save returns null', (
    WidgetTester tester,
  ) async {
    final db = _inMemoryDb();
    addTearDown(db.close);
    final container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);

    await container
        .read(historyRepositoryProvider)
        .save(
          report: _makeReport('https://fail.example', domain: 'fail.example'),
          source: 'paste',
          createdAtMs: 1700000000000,
        );

    await tester.pumpWidget(_wrapHistory(db: db, exporter: _FakeExporter()));
    await tester.pumpAndSettle();

    await tester.drag(find.text('fail.example'), const Offset(-500, 0));
    await pumpUntil(
      tester,
      () =>
          find.text('fail.example').evaluate().isEmpty &&
          find.text('Undo').evaluate().isNotEmpty,
    );
    await tester.pumpAndSettle();

    await tester.runAsync(
      () => container.read(settingsRepositoryProvider).setHistoryEnabled(false),
    );

    await tester.tap(find.text('Undo'));
    await pumpUntil(
      tester,
      () =>
          find.text(AppMessages.textFor(AppMessages.eDb)).evaluate().isNotEmpty,
    );

    expect(find.text(AppMessages.textFor(AppMessages.eDb)), findsOneWidget);
  });
}
