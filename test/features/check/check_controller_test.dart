import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quish_engine/quish_engine.dart';
import 'package:quishcheck/data/db/app_database.dart';
import 'package:quishcheck/data/providers.dart';
import 'package:quishcheck/data/repositories/lists_repository.dart';
import 'package:quishcheck/features/check/check_controller.dart';

void main() {
  test('check controller returns engine report', () async {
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

    final report = await container
        .read(checkControllerProvider.notifier)
        .check('https://example.com');

    expect(report, isA<CheckReport>());
    expect(report.kind, PayloadKind.url);
    expect(report.displayTarget, 'example.com');
    expect(container.read(checkControllerProvider), same(report));
  });

  test('allow list entry suppresses finding end-to-end', () async {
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

    const url = 'http://example.com';
    final before = await container
        .read(checkControllerProvider.notifier)
        .check(url);
    expect(before.findings.any((f) => f.suppressible), isTrue);

    await container
        .read(listsRepositoryProvider)
        .add(ListKind.allow, 'example.com', createdAtMs: 1);

    final after = await container
        .read(checkControllerProvider.notifier)
        .check(url);
    expect(after.findings.where((f) => f.suppressible), isEmpty);
  });
}
