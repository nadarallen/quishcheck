import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quishcheck/data/db/app_database.dart';
import 'package:quishcheck/data/providers.dart';
import 'package:quishcheck/features/expand/expand_providers.dart';
import 'package:quishcheck/main.dart';
import 'package:quishcheck/platform/share_channel.dart';

import '../support/fake_share_channel.dart';

import 'package:quishcheck/net/safe_http_transport.dart';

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
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                shareChannelProvider.overrideWithValue(FakeShareChannel()),
              ],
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

  testWidgets('setting on but no consent -> 0 transport calls', (
    WidgetTester tester,
  ) async {
    var transportCalls = 0;
    final fakeTransport = _CountingTransport(() => transportCalls++);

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

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          httpTransportProvider.overrideWithValue(fakeTransport),
          shareChannelProvider.overrideWithValue(FakeShareChannel()),
        ],
        child: const QuishCheckApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), 'https://example.com');
    await tester.tap(find.text('Check text or link'));
    await _pumpUntil(tester, () => find.text('Verdict').evaluate().isNotEmpty);

    await _pumpUntil(
      tester,
      () => find.text('Expand redirects').evaluate().isNotEmpty,
    );

    await tester.tap(find.text('Expand redirects'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(transportCalls, 0);
  });
}

final class _CountingTransport implements HttpTransport {
  _CountingTransport(this._onCall);

  final void Function() _onCall;

  @override
  Future<HopResponse> head(
    Uri url,
    InternetAddress pinned, {
    required Duration timeout,
    Future<void>? cancelSignal,
  }) async {
    _onCall();
    return const HopResponse(statusCode: 200);
  }

  @override
  Future<HopResponse> getFirstByte(
    Uri url,
    InternetAddress pinned, {
    required Duration timeout,
    Future<void>? cancelSignal,
  }) async {
    _onCall();
    return const HopResponse(statusCode: 200);
  }
}
