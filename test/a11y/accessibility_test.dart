import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quish_engine/quish_engine.dart';
import 'package:quishcheck/app/theme.dart';
import 'package:quishcheck/data/db/app_database.dart';
import 'package:quishcheck/data/providers.dart';
import 'package:quishcheck/features/history/history_page.dart';
import 'package:quishcheck/features/home/home_page.dart';
import 'package:quishcheck/features/verdict/verdict_page.dart';

AppDatabase _inMemoryDb() {
  return AppDatabase(
    DatabaseConnection(
      NativeDatabase.memory(),
      closeStreamsSynchronously: true,
    ),
  );
}

CheckReport _sampleReport(Verdict verdict) {
  final score = switch (verdict) {
    Verdict.noFlags => 0,
    Verdict.caution => 35,
    Verdict.dangerous => 85,
  };
  return CheckReport(
    input: 'https://login.example.com/verify',
    kind: PayloadKind.url,
    displayTarget: 'login.example.com',
    registrableDomain: 'example.com',
    findings: const [],
    score: score,
    verdict: verdict,
    engineVersion: '1.0.0',
    rulesetVersion: '1.0.0',
  );
}

Future<void> _checkGuidelines(
  WidgetTester tester, {
  required ThemeData theme,
  required Widget home,
  required AppDatabase db,
}) async {
  final handle = tester.ensureSemantics();
  try {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp(theme: theme, home: home),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  } finally {
    handle.dispose();
  }
}

void main() {
  for (final entry in {
    'light': AppTheme.light,
    'dark': AppTheme.dark,
  }.entries) {
    final themeName = entry.key;
    final theme = entry.value;

    testWidgets('home meets a11y guidelines ($themeName)', (tester) async {
      final db = _inMemoryDb();
      addTearDown(db.close);
      await _checkGuidelines(
        tester,
        theme: theme,
        home: const HomePage(),
        db: db,
      );
    });

    for (final verdict in Verdict.values) {
      testWidgets(
        'verdict ${verdict.name} meets a11y guidelines ($themeName)',
        (tester) async {
          final db = _inMemoryDb();
          addTearDown(db.close);
          await _checkGuidelines(
            tester,
            theme: theme,
            home: VerdictPage(
              report: _sampleReport(verdict),
              saveToHistory: false,
            ),
            db: db,
          );
        },
      );
    }

    testWidgets('history meets a11y guidelines ($themeName)', (tester) async {
      final db = _inMemoryDb();
      addTearDown(db.close);
      await _checkGuidelines(
        tester,
        theme: theme,
        home: const HistoryPage(),
        db: db,
      );
    });
  }
}
