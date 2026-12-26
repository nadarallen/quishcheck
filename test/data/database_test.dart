import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quish_engine/quish_engine.dart';
import 'package:quishcheck/data/db/app_database.dart';
import 'package:quishcheck/data/repositories/history_repository.dart';
import 'package:quishcheck/data/repositories/lists_repository.dart';
import 'package:quishcheck/data/repositories/settings_repository.dart';

AppDatabase _openInMemoryDb() {
  return AppDatabase(
    DatabaseConnection(
      NativeDatabase.memory(),
      closeStreamsSynchronously: true,
    ),
  );
}

void main() {
  late AppDatabase db;
  late HistoryRepository history;
  late ListsRepository lists;
  late SettingsRepository settings;

  setUp(() {
    db = _openInMemoryDb();
    history = HistoryRepository(db);
    lists = ListsRepository(db);
    settings = SettingsRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('save and read back report json', () async {
    final report = const QuishEngine().analyze('https://example.test/login');
    final id = await history.save(
      report: report,
      source: 'paste',
      createdAtMs: 1000,
    );

    expect(id, isNotNull);
    final loaded = await history.byId(id!);
    expect(loaded, isNotNull);
    expect(loaded!.report, equals(report));
    expect(loaded.source, equals('paste'));
    expect(loaded.createdAtMs, equals(1000));
  });

  test('search by host and vpa', () async {
    final urlReport = const QuishEngine().analyze(
      'https://shop.example.test/a',
    );
    final upiReport = const QuishEngine().analyze(
      'upi://pay?pa=merchant@bank&pn=Shop',
    );
    await history.save(report: urlReport, source: 'paste', createdAtMs: 1000);
    await history.save(report: upiReport, source: 'scan', createdAtMs: 2000);

    final byHost = await history.watchAll(query: 'shop.example.test').first;
    expect(byHost.length, 1);
    expect(byHost.first.report.input, urlReport.input);

    final byVpa = await history.watchAll(query: 'merchant@bank').first;
    expect(byVpa.length, 1);
    expect(byVpa.first.report.input, upiReport.input);
  });

  test('prune removes only older rows', () async {
    final report = const QuishEngine().analyze('https://example.test/');
    const nowMs = 100 * Duration.millisecondsPerDay;
    const oldMs = nowMs - 10 * Duration.millisecondsPerDay;
    const recentMs = nowMs - 2 * Duration.millisecondsPerDay;

    await history.save(report: report, source: 'paste', createdAtMs: oldMs);
    await history.save(report: report, source: 'paste', createdAtMs: recentMs);

    final deleted = await history.pruneOlderThan(7, nowMs);
    expect(deleted, 1);

    final remaining = await history.watchAll().first;
    expect(remaining.length, 1);
    expect(remaining.first.createdAtMs, recentMs);
  });

  test('retention 0 keeps all', () async {
    final report = const QuishEngine().analyze('https://example.test/');
    await history.save(report: report, source: 'paste', createdAtMs: 1);

    final deleted = await history.pruneOlderThan(0, 999999999999);
    expect(deleted, 0);

    final remaining = await history.watchAll().first;
    expect(remaining.length, 1);
  });

  test('adding to deny removes from allow', () async {
    await lists.add(ListKind.allow, 'example.test', createdAtMs: 100);
    var current = await lists.watch().first;
    expect(current.allow, contains('example.test'));
    expect(current.deny, isEmpty);

    await lists.add(ListKind.deny, 'example.test', createdAtMs: 200);
    current = await lists.watch().first;
    expect(current.allow, isEmpty);
    expect(current.deny, contains('example.test'));
  });

  test('unique kind/value', () async {
    await lists.add(ListKind.allow, 'example.test', createdAtMs: 100);
    await lists.add(ListKind.allow, 'example.test', createdAtMs: 200);

    final current = await lists.watch().first;
    expect(current.allow.length, 1);
  });

  test('settings defaults', () async {
    expect(await settings.getHistoryEnabled(), isTrue);
    expect(await settings.getRetentionDays(), 90);
    expect(await settings.getExpansionEnabled(), isFalse);
    expect(await settings.getCameraRationaleSeen(), isFalse);
  });

  test('history disabled -> save is a no-op', () async {
    await settings.setHistoryEnabled(false);
    final report = const QuishEngine().analyze('https://example.test/');
    final id = await history.save(
      report: report,
      source: 'paste',
      createdAtMs: 1000,
    );

    expect(id, isNull);
    final all = await history.watchAll().first;
    expect(all, isEmpty);
  });
}
