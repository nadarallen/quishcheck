import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quish_engine/quish_engine.dart';
import 'package:quishcheck/data/db/app_database.dart';
import 'package:quishcheck/data/providers.dart';
import 'package:quishcheck/features/expand/expand_providers.dart';
import 'package:quishcheck/features/expand/expansion_service.dart';
import 'package:quishcheck/features/expand/models.dart';
import 'package:quishcheck/features/verdict/verdict_page.dart';
import 'package:quishcheck/net/resolver.dart';
import 'package:quishcheck/net/safe_http_transport.dart';

import '../history/pump_until.dart';

final class _FakeTransport implements HttpTransport {
  _FakeTransport(this.responses);

  final Map<Uri, HopResponse> responses;
  int calls = 0;

  @override
  Future<HopResponse> head(
    Uri url,
    InternetAddress pinned, {
    required Duration timeout,
    Future<void>? cancelSignal,
  }) async {
    calls++;
    return responses[url] ?? const HopResponse(statusCode: 200);
  }

  @override
  Future<HopResponse> getFirstByte(
    Uri url,
    InternetAddress pinned, {
    required Duration timeout,
    Future<void>? cancelSignal,
  }) async {
    calls++;
    return responses[url] ?? const HopResponse(statusCode: 200);
  }
}

final class _FakeResolver implements AddressResolver {
  @override
  Future<List<InternetAddress>> lookup(String host) async => [
    InternetAddress('93.184.216.34'),
  ];
}

void main() {
  test('expand without token throws ExpansionDisabled', () async {
    final transport = _FakeTransport({});
    final service = ExpansionService(
      netClient: SafeNetClient(transport: transport, resolver: _FakeResolver()),
      engine: QuishEngine(),
      isEnabled: () => false,
    );
    final url = Uri.parse('https://example.com');
    final token = ConsentToken(url, DateTime.now());

    await expectLater(
      service.expand(url, token),
      throwsA(isA<ExpansionDisabled>()),
    );
    expect(transport.calls, 0);
  });

  test('token single use', () {
    final url = Uri.parse('https://example.com');
    final now = DateTime(2026, 1, 1);
    final token = ConsentToken(url, now);

    expect(token.consume(url, now), isTrue);
    expect(token.consume(url, now), isFalse);
  });

  test('token bound to url', () {
    final url = Uri.parse('https://example.com/a');
    final other = Uri.parse('https://example.com/b');
    final now = DateTime(2026, 1, 1);
    final token = ConsentToken(url, now);

    expect(token.consume(other, now), isFalse);
  });

  testWidgets('button hidden when setting off', (WidgetTester tester) async {
    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    addTearDown(db.close);

    final report = QuishEngine().analyze('https://example.com');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          home: VerdictPage(report: report, saveToHistory: true),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Expand redirects'), findsNothing);
  });

  testWidgets('result saved with history', (WidgetTester tester) async {
    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    addTearDown(db.close);

    await tester.runAsync(() async {
      await db
          .into(db.settings)
          .insertOnConflictUpdate(
            const SettingsCompanion(
              key: Value('expansion_enabled'),
              value: Value('true'),
            ),
          );
      await db
          .into(db.settings)
          .insertOnConflictUpdate(
            const SettingsCompanion(
              key: Value('history_enabled'),
              value: Value('true'),
            ),
          );
    });

    final transport = _FakeTransport({
      Uri.parse('https://example.com'): const HopResponse(statusCode: 200),
    });
    final report = QuishEngine().analyze('https://example.com');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          httpTransportProvider.overrideWithValue(transport),
          addressResolverProvider.overrideWithValue(_FakeResolver()),
        ],
        child: MaterialApp(
          home: VerdictPage(report: report, saveToHistory: true),
        ),
      ),
    );
    await pumpUntil(
      tester,
      () => find.text('Expand redirects').evaluate().isNotEmpty,
    );

    await tester.tap(find.text('Expand redirects'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Expand'));
    await pumpUntil(
      tester,
      () => find.text('Redirect chain').evaluate().isNotEmpty,
    );

    expect(transport.calls, 1);
    expect(find.text('Hop 1 · HTTP 200 · No warning signs'), findsOneWidget);

    final rows = await tester.runAsync(() => db.select(db.checks).get());
    expect(rows, isNotEmpty);
    final saved = rows!.last.expansionJson;
    expect(saved, isNotNull);
    final decoded = jsonDecode(saved!) as Map<String, Object?>;
    expect(decoded['stop'], 'completed');
  });

  testWidgets('setting turned off before confirm sends 0 transport calls', (
    WidgetTester tester,
  ) async {
    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    addTearDown(db.close);

    await tester.runAsync(() async {
      await db
          .into(db.settings)
          .insertOnConflictUpdate(
            const SettingsCompanion(
              key: Value('expansion_enabled'),
              value: Value('true'),
            ),
          );
      await db
          .into(db.settings)
          .insertOnConflictUpdate(
            const SettingsCompanion(
              key: Value('history_enabled'),
              value: Value('true'),
            ),
          );
    });

    final transport = _FakeTransport({});
    final report = QuishEngine().analyze('https://example.com');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          httpTransportProvider.overrideWithValue(transport),
          addressResolverProvider.overrideWithValue(_FakeResolver()),
        ],
        child: MaterialApp(
          home: VerdictPage(report: report, saveToHistory: true),
        ),
      ),
    );
    await pumpUntil(
      tester,
      () => find.text('Expand redirects').evaluate().isNotEmpty,
    );

    await tester.tap(find.text('Expand redirects'));
    await tester.pumpAndSettle();

    await tester.runAsync(
      () => db
          .into(db.settings)
          .insertOnConflictUpdate(
            const SettingsCompanion(
              key: Value('expansion_enabled'),
              value: Value('false'),
            ),
          ),
    );

    await tester.tap(find.text('Expand'));
    await pumpUntil(
      tester,
      () => find
          .text('Link expansion is turned off in settings.')
          .evaluate()
          .isNotEmpty,
    );

    expect(transport.calls, 0);
  });

  testWidgets('cancel ends run and shows cancelled text', (
    WidgetTester tester,
  ) async {
    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    addTearDown(db.close);

    await tester.runAsync(() async {
      await db
          .into(db.settings)
          .insertOnConflictUpdate(
            const SettingsCompanion(
              key: Value('expansion_enabled'),
              value: Value('true'),
            ),
          );
      await db
          .into(db.settings)
          .insertOnConflictUpdate(
            const SettingsCompanion(
              key: Value('history_enabled'),
              value: Value('true'),
            ),
          );
    });

    final completer = Completer<HopResponse>();
    final transport = _CompleterTransport(completer);
    final report = QuishEngine().analyze('https://example.com');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          httpTransportProvider.overrideWithValue(transport),
          addressResolverProvider.overrideWithValue(_FakeResolver()),
        ],
        child: MaterialApp(
          home: VerdictPage(report: report, saveToHistory: true),
        ),
      ),
    );
    await pumpUntil(
      tester,
      () => find.text('Expand redirects').evaluate().isNotEmpty,
    );

    await tester.tap(find.text('Expand redirects'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Expand'));
    await pumpUntil(
      tester,
      () =>
          find.byType(AlertDialog).evaluate().isEmpty &&
          find.text('Expanding redirects…').evaluate().length == 1,
    );

    await tester.tap(find.text('Cancel'));
    await pumpUntil(
      tester,
      () =>
          find.textContaining('Expansion was cancelled.').evaluate().isNotEmpty,
    );
  });

  testWidgets('leaving page while running cancels and throws nothing', (
    WidgetTester tester,
  ) async {
    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    addTearDown(db.close);

    await tester.runAsync(() async {
      await db
          .into(db.settings)
          .insertOnConflictUpdate(
            const SettingsCompanion(
              key: Value('expansion_enabled'),
              value: Value('true'),
            ),
          );
      await db
          .into(db.settings)
          .insertOnConflictUpdate(
            const SettingsCompanion(
              key: Value('history_enabled'),
              value: Value('true'),
            ),
          );
    });

    final completer = Completer<HopResponse>();
    final transport = _CompleterTransport(completer);
    final report = QuishEngine().analyze('https://example.com');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          httpTransportProvider.overrideWithValue(transport),
          addressResolverProvider.overrideWithValue(_FakeResolver()),
        ],
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        VerdictPage(report: report, saveToHistory: false),
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await pumpUntil(
      tester,
      () => find.text('Expand redirects').evaluate().isNotEmpty,
    );

    await tester.tap(find.text('Expand redirects'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Expand'));
    await pumpUntil(
      tester,
      () =>
          find.byType(AlertDialog).evaluate().isEmpty &&
          find.text('Expanding redirects…').evaluate().length == 1,
    );

    await tester.pageBack();
    await pumpUntil(
      tester,
      () =>
          find.text('Expanding redirects…').evaluate().isEmpty &&
          find.text('Open').evaluate().isNotEmpty,
    );
    expect(transport.sawCancel, isTrue);
    completer.complete(const HopResponse(statusCode: 200));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'double tap on button gives one dialog and on Expand one request',
    (WidgetTester tester) async {
      final db = AppDatabase(
        DatabaseConnection(
          NativeDatabase.memory(),
          closeStreamsSynchronously: true,
        ),
      );
      addTearDown(db.close);

      await tester.runAsync(
        () => db
            .into(db.settings)
            .insertOnConflictUpdate(
              const SettingsCompanion(
                key: Value('expansion_enabled'),
                value: Value('true'),
              ),
            ),
      );

      final transport = _FakeTransport({
        Uri.parse('https://example.com'): const HopResponse(statusCode: 200),
      });
      final report = QuishEngine().analyze('https://example.com');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            httpTransportProvider.overrideWithValue(transport),
            addressResolverProvider.overrideWithValue(_FakeResolver()),
          ],
          child: MaterialApp(
            home: VerdictPage(report: report, saveToHistory: true),
          ),
        ),
      );
      await pumpUntil(
        tester,
        () => find.text('Expand redirects').evaluate().isNotEmpty,
      );

      await tester.tap(find.text('Expand redirects'));
      await tester.tap(find.text('Expand redirects'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);

      await tester.tap(find.text('Expand'));
      await tester.tap(find.text('Expand'), warnIfMissed: false);
      await pumpUntil(
        tester,
        () => find.text('Redirect chain').evaluate().isNotEmpty,
      );

      expect(transport.calls, 1);
    },
  );

  testWidgets('worse hop shows notice at top', (WidgetTester tester) async {
    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    addTearDown(db.close);

    await tester.runAsync(() async {
      await db
          .into(db.settings)
          .insertOnConflictUpdate(
            const SettingsCompanion(
              key: Value('expansion_enabled'),
              value: Value('true'),
            ),
          );
      await db
          .into(db.settings)
          .insertOnConflictUpdate(
            const SettingsCompanion(
              key: Value('history_enabled'),
              value: Value('true'),
            ),
          );
    });

    final transport = _FakeTransport({
      Uri.parse('https://example.com'): const HopResponse(
        statusCode: 302,
        location: 'http://192.168.1.1/login',
      ),
    });
    final report = QuishEngine().analyze('https://example.com');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          httpTransportProvider.overrideWithValue(transport),
          addressResolverProvider.overrideWithValue(_FakeResolver()),
        ],
        child: MaterialApp(
          home: VerdictPage(report: report, saveToHistory: true),
        ),
      ),
    );
    await pumpUntil(
      tester,
      () => find.text('Expand redirects').evaluate().isNotEmpty,
    );

    await tester.tap(find.text('Expand redirects'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Expand'));
    await pumpUntil(
      tester,
      () => find.text('Redirect chain').evaluate().isNotEmpty,
    );

    expect(
      find.text('A redirect hop has a worse verdict than the initial link.'),
      findsOneWidget,
    );
  });

  for (final brightness in [Brightness.light, Brightness.dark]) {
    testWidgets('result at 200% text on 360x640 ($brightness) no overflow', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final db = AppDatabase(
        DatabaseConnection(
          NativeDatabase.memory(),
          closeStreamsSynchronously: true,
        ),
      );
      addTearDown(db.close);

      await tester.runAsync(
        () => db
            .into(db.settings)
            .insertOnConflictUpdate(
              const SettingsCompanion(
                key: Value('expansion_enabled'),
                value: Value('true'),
              ),
            ),
      );

      final transport = _FakeTransport({
        Uri.parse('https://example.com'): const HopResponse(statusCode: 200),
      });
      final report = QuishEngine().analyze('https://example.com');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            httpTransportProvider.overrideWithValue(transport),
            addressResolverProvider.overrideWithValue(_FakeResolver()),
          ],
          child: MaterialApp(
            theme: ThemeData(brightness: brightness),
            home: VerdictPage(report: report, saveToHistory: false),
          ),
        ),
      );
      await pumpUntil(
        tester,
        () => find.text('Expand redirects').evaluate().isNotEmpty,
      );

      await tester.ensureVisible(find.text('Expand redirects'));
      await tester.pump();
      await tester.tap(find.text('Expand redirects'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Expand'));
      await pumpUntil(
        tester,
        () => find.text('Redirect chain').evaluate().isNotEmpty,
      );

      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('history off means nothing is saved', (
    WidgetTester tester,
  ) async {
    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    addTearDown(db.close);

    await tester.runAsync(() async {
      await db
          .into(db.settings)
          .insertOnConflictUpdate(
            const SettingsCompanion(
              key: Value('expansion_enabled'),
              value: Value('true'),
            ),
          );
      await db
          .into(db.settings)
          .insertOnConflictUpdate(
            const SettingsCompanion(
              key: Value('history_enabled'),
              value: Value('false'),
            ),
          );
    });

    final transport = _FakeTransport({
      Uri.parse('https://example.com'): const HopResponse(statusCode: 200),
    });
    final report = QuishEngine().analyze('https://example.com');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          httpTransportProvider.overrideWithValue(transport),
          addressResolverProvider.overrideWithValue(_FakeResolver()),
        ],
        child: MaterialApp(
          home: VerdictPage(report: report, saveToHistory: true),
        ),
      ),
    );
    await pumpUntil(
      tester,
      () => find.text('Expand redirects').evaluate().isNotEmpty,
    );

    await tester.tap(find.text('Expand redirects'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Expand'));
    await pumpUntil(
      tester,
      () => find.text('Redirect chain').evaluate().isNotEmpty,
    );

    final rows = await tester.runAsync(() => db.select(db.checks).get());
    expect(rows, isEmpty);
  });

  testWidgets('button hidden for text or UPI verdict with setting on', (
    WidgetTester tester,
  ) async {
    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    addTearDown(db.close);

    await tester.runAsync(() async {
      await db
          .into(db.settings)
          .insertOnConflictUpdate(
            const SettingsCompanion(
              key: Value('expansion_enabled'),
              value: Value('true'),
            ),
          );
      await db
          .into(db.settings)
          .insertOnConflictUpdate(
            const SettingsCompanion(
              key: Value('history_enabled'),
              value: Value('true'),
            ),
          );
    });

    for (final input in ['hello world', 'upi://pay?pa=merchant@bank&pn=Shop']) {
      final report = QuishEngine().analyze(input);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            home: VerdictPage(report: report, saveToHistory: true),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Expand redirects'), findsNothing);
    }
  });
}

final class _CompleterTransport implements HttpTransport {
  _CompleterTransport(this._completer);

  final Completer<HopResponse> _completer;
  bool sawCancel = false;

  @override
  Future<HopResponse> head(
    Uri url,
    InternetAddress pinned, {
    required Duration timeout,
    Future<void>? cancelSignal,
  }) {
    if (cancelSignal != null) {
      return Future.any([
        _completer.future,
        cancelSignal.then((_) {
          sawCancel = true;
          throw const CancelledException();
        }),
      ]);
    }
    return _completer.future;
  }

  @override
  Future<HopResponse> getFirstByte(
    Uri url,
    InternetAddress pinned, {
    required Duration timeout,
    Future<void>? cancelSignal,
  }) => head(url, pinned, timeout: timeout, cancelSignal: cancelSignal);
}
