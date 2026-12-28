import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quishcheck/data/db/app_database.dart';
import 'package:quishcheck/data/providers.dart';
import 'package:quishcheck/features/settings/settings_page.dart';

import '../history/pump_until.dart';

void main() {
  testWidgets('retention change persists', (WidgetTester tester) async {
    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    addTearDown(db.close);

    final container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: SettingsPage()),
      ),
    );
    await pumpUntil(
      tester,
      () => find.text('History retention').evaluate().isNotEmpty,
    );

    // Expansion toggle is visible in M5 and off by default.
    expect(find.text('Expand shortened links'), findsOneWidget);
    final expandSwitch = tester.widget<SwitchListTile>(
      find.widgetWithText(SwitchListTile, 'Expand shortened links'),
    );
    expect(expandSwitch.value, isFalse);

    await tester.tap(find.byType(DropdownButton<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('365 days').last);
    await tester.pumpAndSettle();

    final saved = await tester.runAsync(
      () => container.read(settingsRepositoryProvider).getRetentionDays(),
    );
    expect(saved, 365);
  });

  testWidgets('turning expansion on is stored', (WidgetTester tester) async {
    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    addTearDown(db.close);

    final container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: SettingsPage()),
      ),
    );
    await pumpUntil(
      tester,
      () => find.text('Expand shortened links').evaluate().isNotEmpty,
    );

    await tester.tap(find.text('Expand shortened links'));
    await tester.pumpAndSettle();

    final enabled = await tester.runAsync(
      () => container.read(settingsRepositoryProvider).getExpansionEnabled(),
    );
    expect(enabled, isTrue);
  });
}
