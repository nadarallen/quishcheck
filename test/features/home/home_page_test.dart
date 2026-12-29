import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quishcheck/data/db/app_database.dart';
import 'package:quishcheck/data/providers.dart';
import 'package:quishcheck/main.dart';
import 'package:quishcheck/platform/share_channel.dart';

import '../../support/fake_share_channel.dart';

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
  testWidgets('paste flow navigates to verdict', (WidgetTester tester) async {
    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    addTearDown(db.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          shareChannelProvider.overrideWithValue(FakeShareChannel()),
        ],
        child: const QuishCheckApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), 'https://example.com');
    await tester.tap(find.text('Check text or link'));
    await _pumpUntil(tester, () => find.text('Verdict').evaluate().isNotEmpty);

    expect(find.text('Verdict'), findsOneWidget);
    expect(find.text('example.com'), findsOneWidget);
  });

  testWidgets('a result with a low finding reads as minor points', (
    WidgetTester tester,
  ) async {
    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    addTearDown(db.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          shareChannelProvider.overrideWithValue(FakeShareChannel()),
        ],
        child: const QuishCheckApp(),
      ),
    );
    await tester.pumpAndSettle();

    for (final (input, line) in [
      ('http://example.com/', 'Only minor points found'),
      ('https://example.org/', 'No warning signs found'),
    ]) {
      await tester.enterText(find.byType(TextFormField), input);
      await tester.tap(find.text('Check text or link'));
      await _pumpUntil(
        tester,
        () => find.text('Verdict').evaluate().isNotEmpty,
      );
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Verdict'), findsNothing);
      await _pumpUntil(tester, () => find.text(line).evaluate().isNotEmpty);
    }

    await tester.ensureVisible(find.text('History'));
    await tester.tap(find.text('History'));
    await _pumpUntil(
      tester,
      () => find.textContaining('Only minor points ·').evaluate().isNotEmpty,
    );
    expect(find.textContaining('No warning signs ·'), findsOneWidget);
  });

  testWidgets('empty paste shows validation message', (
    WidgetTester tester,
  ) async {
    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    addTearDown(db.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          shareChannelProvider.overrideWithValue(FakeShareChannel()),
        ],
        child: const QuishCheckApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), '   ');
    await tester.tap(find.text('Check text or link'));
    await tester.pump();

    expect(find.text('Enter a link, UPI ID, or text to check'), findsOneWidget);
    expect(find.text('Verdict'), findsNothing);
  });
}
