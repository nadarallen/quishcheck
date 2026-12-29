import 'dart:async';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quish_engine/quish_engine.dart';
import 'package:quishcheck/app/theme.dart';
import 'package:quishcheck/data/db/app_database.dart';
import 'package:quishcheck/data/providers.dart';
import 'package:quishcheck/data/repositories/history_repository.dart';
import 'package:quishcheck/features/history/history_page.dart';
import 'package:quishcheck/features/home/home_page.dart';
import 'package:quishcheck/features/settings/settings_page.dart';
import 'package:quishcheck/features/verdict/verdict_page.dart';

class _MockHistoryRepository extends Mock implements HistoryRepository {}

AppDatabase _inMemoryDb() {
  return AppDatabase(
    DatabaseConnection(
      NativeDatabase.memory(),
      closeStreamsSynchronously: true,
    ),
  );
}

CheckReport _sampleReport(
  Verdict verdict, {
  String target = 'https://login.example.com/verify',
  List<Finding> findings = const [],
}) {
  final score = switch (verdict) {
    Verdict.noFlags => 0,
    Verdict.caution => 35,
    Verdict.dangerous => 85,
  };
  return CheckReport(
    input: target,
    kind: PayloadKind.url,
    displayTarget: target,
    registrableDomain: 'example.com',
    findings: findings,
    score: score,
    verdict: verdict,
    engineVersion: '1.0.0',
    rulesetVersion: '1.0.0',
  );
}

Future<void> _pumpAndVerify(
  WidgetTester tester, {
  required double width,
  required ThemeData theme,
  required Widget home,
  required AppDatabase db,
  HistoryRepository? historyRepoOverride,
}) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final handle = tester.ensureSemantics();
  try {
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          if (historyRepoOverride != null)
            historyRepositoryProvider.overrideWithValue(historyRepoOverride),
        ],
        child: MaterialApp(
          theme: theme,
          home: MediaQuery(
            data: MediaQueryData(
              size: Size(width, 900),
              textScaler: const TextScaler.linear(2.0),
            ),
            child: home,
          ),
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  } finally {
    handle.dispose();
  }
}

void main() {
  const widths = [320.0, 400.0, 900.0];
  final themes = {'light': AppTheme.light, 'dark': AppTheme.dark};

  for (final themeEntry in themes.entries) {
    final themeName = themeEntry.key;
    final theme = themeEntry.value;

    for (final width in widths) {
      testWidgets('home at ${width}dp ($themeName)', (tester) async {
        final db = _inMemoryDb();
        addTearDown(db.close);
        await _pumpAndVerify(
          tester,
          width: width,
          theme: theme,
          home: const HomePage(),
          db: db,
        );
      });

      for (final verdict in Verdict.values) {
        testWidgets('verdict ${verdict.name} at ${width}dp ($themeName)', (
          tester,
        ) async {
          final db = _inMemoryDb();
          addTearDown(db.close);
          await _pumpAndVerify(
            tester,
            width: width,
            theme: theme,
            home: VerdictPage(
              report: _sampleReport(
                verdict,
                findings: const [
                  Finding(
                    ruleId: 'TEST-1',
                    severity: Severity.high,
                    weight: 40,
                    title: 'Sample finding',
                    explanation: 'Plain explanation of the risk.',
                    suppressible: true,
                  ),
                ],
              ),
              saveToHistory: false,
            ),
            db: db,
          );
        });
      }

      testWidgets('history empty at ${width}dp ($themeName)', (tester) async {
        final db = _inMemoryDb();
        addTearDown(db.close);
        await _pumpAndVerify(
          tester,
          width: width,
          theme: theme,
          home: const HistoryPage(),
          db: db,
        );
      });

      testWidgets('settings at ${width}dp ($themeName)', (tester) async {
        final db = _inMemoryDb();
        addTearDown(db.close);
        await _pumpAndVerify(
          tester,
          width: width,
          theme: theme,
          home: const SettingsPage(),
          db: db,
        );
      });
    }
  }

  testWidgets('history no match, off, error, and long target', (tester) async {
    final db = _inMemoryDb();
    addTearDown(db.close);

    // History off
    await tester.runAsync(() async {
      await db
          .into(db.settings)
          .insertOnConflictUpdate(
            SettingsCompanion.insert(key: 'history_enabled', value: 'false'),
          );
    });
    await _pumpAndVerify(
      tester,
      width: 400,
      theme: AppTheme.light,
      home: const HistoryPage(),
      db: db,
    );
    expect(find.text('History saving is turned off.'), findsOneWidget);

    // History error
    final mockRepo = _MockHistoryRepository();
    when(() => mockRepo.watchAll(query: any(named: 'query')))
        .thenAnswer((_) => Stream<List<HistoryEntry>>.error(Exception('db')));
    await _pumpAndVerify(
      tester,
      width: 400,
      theme: AppTheme.dark,
      home: const HistoryPage(),
      db: db,
      historyRepoOverride: mockRepo,
    );
    expect(find.text('Try again'), findsOneWidget);

    // Long target
    final longTarget = 'https://very-long-subdomain.example.com/${'a' * 120}';
    when(() => mockRepo.watchAll(query: any(named: 'query'))).thenAnswer(
      (_) => Stream.value([
        HistoryEntry(
          id: 1,
          createdAtMs: DateTime.now().millisecondsSinceEpoch,
          source: 'paste',
          report: _sampleReport(Verdict.dangerous, target: longTarget),
        ),
      ]),
    );
    await _pumpAndVerify(
      tester,
      width: 320,
      theme: AppTheme.light,
      home: const HistoryPage(),
      db: db,
      historyRepoOverride: mockRepo,
    );
    expect(find.textContaining('Dangerous'), findsOneWidget);
  });
}
