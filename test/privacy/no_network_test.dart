import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quishcheck/data/db/app_database.dart';
import 'package:quishcheck/data/providers.dart';
import 'package:quishcheck/main.dart';

Future<void> _pumpUntil(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 100 && !done(); i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
  expect(done(), isTrue, reason: 'condition not reached');
}

void main() {
  test('control: HttpOverrides zone catches deliberate network request', () {
    var attempts = 0;

    expect(
      () => HttpOverrides.runZoned(
        () {
          HttpClient().getUrl(Uri.parse('https://example.com'));
        },
        createHttpClient: (_) {
          attempts++;
          throw StateError('network');
        },
      ),
      throwsStateError,
    );
    expect(attempts, 1);
  });

  testWidgets(
    'paste -> verdict -> save -> history -> detail makes no network calls',
    (WidgetTester tester) async {
      var attempts = 0;
      // M5 adds the FakeHttpTransport provider override counter.

      await HttpOverrides.runZoned(
        () async {
          final db = AppDatabase(
            DatabaseConnection(
              NativeDatabase.memory(),
              closeStreamsSynchronously: true,
            ),
          );
          addTearDown(db.close);

          await tester.pumpWidget(
            ProviderScope(
              overrides: [appDatabaseProvider.overrideWithValue(db)],
              child: const QuishCheckApp(),
            ),
          );
          await tester.pumpAndSettle();

          // Paste and check.
          await tester.enterText(
            find.byType(TextFormField),
            'https://example.com',
          );
          await tester.tap(find.text('Check text or link'));
          await _pumpUntil(
            tester,
            () => find.text('Verdict').evaluate().isNotEmpty,
          );
          expect(find.text('example.com'), findsOneWidget);

          // Return home, open history, then open the saved detail.
          await tester.pageBack();
          await _pumpUntil(
            tester,
            () => find.byTooltip('History').evaluate().isNotEmpty,
          );
          await tester.tap(find.byTooltip('History'));
          await _pumpUntil(
            tester,
            () => find.text('example.com').evaluate().isNotEmpty,
          );
          await tester.tap(find.text('example.com'));
          await _pumpUntil(
            tester,
            () => find.text('Verdict').evaluate().isNotEmpty,
          );
        },
        createHttpClient: (_) {
          attempts++;
          throw StateError('network');
        },
      );

      expect(attempts, 0);
    },
  );
}
