import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quishcheck/app/router.dart';
import 'package:quishcheck/data/db/app_database.dart';
import 'package:quishcheck/data/providers.dart';
import 'package:quishcheck/features/input/share/share_listener.dart';
import 'package:quishcheck/platform/share_channel.dart';

import '../../../support/fake_share_channel.dart';

AppDatabase _inMemoryDb() {
  return AppDatabase(
    DatabaseConnection(
      NativeDatabase.memory(),
      closeStreamsSynchronously: true,
    ),
  );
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
  late AppDatabase db;

  setUp(() {
    db = _inMemoryDb();
  });

  tearDown(() async {
    await db.close();
  });

  Widget buildApp(
    GlobalKey<ScaffoldMessengerState> messengerKey,
    FakeShareChannel shareChannel,
  ) {
    return ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        shareChannelProvider.overrideWithValue(shareChannel),
      ],
      child: Consumer(
        builder: (context, ref, _) {
          final router = ref.watch(routerProvider);
          return ShareListener(
            scaffoldMessengerKey: messengerKey,
            child: MaterialApp.router(
              scaffoldMessengerKey: messengerKey,
              routerConfig: router,
            ),
          );
        },
      ),
    );
  }

  testWidgets('null initial share does nothing', (tester) async {
    final shareChannel = FakeShareChannel();
    addTearDown(shareChannel.dispose);

    await tester.pumpWidget(
      buildApp(GlobalKey<ScaffoldMessengerState>(), shareChannel),
    );
    await tester.pumpAndSettle();

    expect(find.text('Verdict'), findsNothing);
  });

  testWidgets('initial share routes to verdict and shows truncated note', (
    tester,
  ) async {
    final shareChannel = FakeShareChannel(
      initialShare: const ShareText(
        text: 'https://example.test/truncated',
        truncated: true,
      ),
    );
    addTearDown(shareChannel.dispose);

    await tester.pumpWidget(
      buildApp(GlobalKey<ScaffoldMessengerState>(), shareChannel),
    );
    await _pumpUntil(tester, () => find.text('Verdict').evaluate().isNotEmpty);

    expect(find.text('Verdict'), findsOneWidget);
    expect(
      find.text(
        'Shared text was truncated at 4,096 characters; the end of a link may be missing.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('stream share while running routes to verdict and last wins', (
    tester,
  ) async {
    final shareChannel = FakeShareChannel();
    addTearDown(shareChannel.dispose);

    await tester.pumpWidget(
      buildApp(GlobalKey<ScaffoldMessengerState>(), shareChannel),
    );
    await tester.pumpAndSettle();

    shareChannel.emit(
      const ShareText(text: 'https://first.example.test/', truncated: false),
    );
    shareChannel.emit(
      const ShareText(text: 'https://second.example.test/', truncated: false),
    );

    await _pumpUntil(
      tester,
      () => find.textContaining('second.example.test').evaluate().isNotEmpty,
    );

    expect(find.text('Verdict'), findsOneWidget);
    expect(find.textContaining('second.example.test'), findsWidgets);
  });
}
