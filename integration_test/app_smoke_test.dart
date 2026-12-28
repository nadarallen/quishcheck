import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:quishcheck/data/db/app_database.dart';
import 'package:quishcheck/data/providers.dart';
import 'package:quishcheck/main.dart';
import 'package:quishcheck/platform/share_channel.dart';

class _FakeShareChannel implements ShareChannel {
  @override
  Future<SharePayload?> getInitialShare() async => null;

  @override
  Stream<SharePayload> get shares => const Stream<SharePayload>.empty();

  @override
  Future<bool> discardFile(String path) async => true;
}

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
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('smoke: paste userinfo URL shows dangerous verdict', (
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
          shareChannelProvider.overrideWithValue(_FakeShareChannel()),
        ],
        child: const QuishCheckApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField),
      'https://user@example.com/login',
    );
    await tester.tap(find.text('Check text or link'));
    await _pumpUntil(tester, () => find.text('Verdict').evaluate().isNotEmpty);

    expect(find.text('Dangerous'), findsOneWidget);
  });
}
